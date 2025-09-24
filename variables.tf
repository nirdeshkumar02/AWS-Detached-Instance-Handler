variable "aws_region" {
  description = "The AWS region to deploy the resources in."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "A unique name for the project to prefix resources."
  type        = string
  default     = "detached-instance-handler"
}

variable "notification_email" {
  description = "The email address to receive termination notifications."
  type        = string
}

variable "wait_seconds" {
  description = "The number of seconds to wait before terminating the instance (default is 7 days)."
  type        = number
  default     = 604800
}