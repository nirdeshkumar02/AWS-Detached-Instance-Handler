terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

module "delayed_terminator" {
  source = "./modules/delayed_terminator"
  
  project_name       = var.project_name
  lambda_folder      = "./lambda"
  wait_seconds       = var.wait_seconds
  notification_email = var.notification_email
}