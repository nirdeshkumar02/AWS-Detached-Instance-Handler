output "sns_topic_arn" {
  value = aws_sns_topic.termination_notification_topic.arn
}

output "step_functions_arn" {
  value = aws_sfn_state_machine.delayed_termination_workflow.arn
}