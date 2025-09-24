# Data source to package the Lambda code
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = var.lambda_folder
  output_path = "${path.module}/lambda.zip"
}

# 1. IAM Role for Lambda
resource "aws_iam_role" "lambda_executor_role" {
  name = "${var.project_name}-lambda-executor-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Action = "sts:AssumeRole",
      Effect = "Allow",
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_executor_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "ec2_sns_policy" {
  name = "ec2-sns-policy"
  role = aws_iam_role.lambda_executor_role.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect   = "Allow",
        Action   = ["ec2:TerminateInstances", "ec2:DescribeInstances"],
        Resource = "*"
      },
      {
        Effect   = "Allow",
        Action   = "sns:Publish",
        Resource = aws_sns_topic.termination_notification_topic.arn
      }
    ]
  })
}

# 2. SNS Topic and Subscription
resource "aws_sns_topic" "termination_notification_topic" {
  name = "${var.project_name}-termination-notifications"
}

resource "aws_sns_topic_subscription" "email_subscription" {
  topic_arn = aws_sns_topic.termination_notification_topic.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

# 3. Lambda Function
resource "aws_lambda_function" "delayed_terminator" {
  function_name    = "${var.project_name}-lambda"
  handler          = "main.lambda_handler"
  runtime          = "python3.9"
  role             = aws_iam_role.lambda_executor_role.arn
  timeout          = 30
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  
  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.termination_notification_topic.arn
    }
  }
}

# 4. Step Functions and EventBridge
resource "aws_iam_role" "sfn_role" {
  name = "${var.project_name}-sfn-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Action = "sts:AssumeRole",
      Effect = "Allow",
      Principal = { Service = "states.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "sfn_invoke_lambda_policy" {
  name = "sfn-invoke-lambda-policy"
  role = aws_iam_role.sfn_role.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect   = "Allow",
      Action   = "lambda:InvokeFunction",
      Resource = aws_lambda_function.delayed_terminator.arn
    }]
  })
}

resource "aws_sfn_state_machine" "delayed_termination_workflow" {
  name     = "${var.project_name}-workflow"
  role_arn = aws_iam_role.sfn_role.arn
  definition = jsonencode({
    Comment = "Delayed EC2 instance termination workflow.",
    StartAt = "Wait",
    States = {
      Wait = {
        Type    = "Wait",
        Seconds = var.wait_seconds,
        Next    = "TerminateInstance"
      },
      TerminateInstance = {
        Type     = "Task",
        Resource = "arn:aws:states:::lambda:invoke",
        Parameters = {
          "FunctionName" = aws_lambda_function.delayed_terminator.arn,
          "Payload" = { "instance_id.$" = "$.detail.instance-id" }
        },
        End = true
      }
    }
  })
}

resource "aws_cloudwatch_event_rule" "asg_detach_rule" {
  name          = "${var.project_name}-asg-detach-event-rule"
  event_pattern = jsonencode({
    "source"      : ["aws.autoscaling"],
    "detail-type" : ["EC2 Instance-launch-and-terminate"],
    "detail"      : {
      "EC2Instance-lifecycle-action": ["EC2_INSTANCE_TERMINATING"],
      "Event"                       : ["DETACHED"]
    }
  })
}

resource "aws_cloudwatch_event_target" "sfn_target" {
  rule      = aws_cloudwatch_event_rule.asg_detach_rule.name
  arn       = aws_sfn_state_machine.delayed_termination_workflow.arn
  role_arn  = aws_iam_role.sfn_role.arn
}

resource "aws_lambda_permission" "allow_sfn_to_invoke_lambda" {
  statement_id  = "AllowExecutionFromStepFunctions"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.delayed_terminator.function_name
  principal     = "states.amazonaws.com"
  source_arn    = aws_sfn_state_machine.delayed_termination_workflow.arn
}