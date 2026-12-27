terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.4"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

provider "aws" {
  alias  = "replica"
  region = "us-west-2"
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

resource "aws_kms_key" "primary" {
  description             = "Primary CMK for Secrets Manager (us-east-1)"
  deletion_window_in_days = 30
  enable_key_rotation     = true
}

resource "aws_kms_key" "replica" {
  provider = aws.replica

  description             = "Replica CMK for Secrets Manager (us-west-2)"
  deletion_window_in_days = 30
  enable_key_rotation     = true
}

resource "aws_iam_role" "rotation_lambda" {
  name = "example-secret-rotation-lambda"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

data "archive_file" "rotator" {
  type        = "zip"
  output_path = "${path.module}/rotator.zip"

  source {
    content  = "def handler(event, context):\n    return {}\n"
    filename = "index.py"
  }
}

resource "aws_lambda_function" "rotator" {
  function_name    = "example-secret-rotator"
  role             = aws_iam_role.rotation_lambda.arn
  handler          = "index.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.rotator.output_path
  source_code_hash = data.archive_file.rotator.output_base64sha256
}

data "aws_iam_policy_document" "secret_resource" {
  statement {
    sid    = "AllowAppReadOnly"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/app"]
    }

    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["*"]
  }
}

module "secret" {
  source = "../.."

  name                    = "example-app/complete"
  description             = "Illustrates every input the module exposes."
  kms_key_id              = aws_kms_key.primary.arn
  recovery_window_in_days = 7

  secret_value = jsonencode({
    username = "appuser"
    password = "change-me-on-first-rotation"
  })

  rotation_lambda_arn = aws_lambda_function.rotator.arn
  rotate_immediately  = false
  rotation_rules = {
    automatically_after_days = 30
    duration                 = "3h"
  }

  replica = [
    {
      region     = "us-west-2"
      kms_key_id = aws_kms_key.replica.arn
    }
  ]

  resource_policy     = data.aws_iam_policy_document.secret_resource.json
  block_public_policy = true

  tags = {
    Project     = "example-complete"
    Environment = "dev"
  }
}

output "secret_arn" {
  value = module.secret.arn
}

output "rotation_enabled" {
  value = module.secret.rotation_enabled
}
