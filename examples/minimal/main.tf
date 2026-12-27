terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_kms_key" "secrets" {
  description             = "Example CMK for Secrets Manager"
  deletion_window_in_days = 30
  enable_key_rotation     = true
}

module "secret" {
  source = "../.."

  name       = "my-app/database/password"
  kms_key_id = aws_kms_key.secrets.arn

  secret_value = "change-me-after-first-rotation"

  tags = {
    Project = "example-minimal"
  }
}

output "secret_arn" {
  value = module.secret.arn
}
