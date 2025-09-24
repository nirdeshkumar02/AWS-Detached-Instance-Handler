output "sns_topic_arn" {
  description = "The ARN of the SNS topic for notifications."
  value       = module.delayed_terminator.sns_topic_arn
}

output "step_functions_arn" {
  description = "The ARN of the Step Functions state machine."
  value       = module.delayed_terminator.step_functions_arn
}