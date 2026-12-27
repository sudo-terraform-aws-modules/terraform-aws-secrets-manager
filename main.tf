resource "aws_secretsmanager_secret" "this" {
  count = var.create ? 1 : 0

  name                           = var.name
  description                    = var.description
  kms_key_id                     = var.kms_key_id
  recovery_window_in_days        = var.recovery_window_in_days
  force_overwrite_replica_secret = var.force_overwrite_replica_secret
  tags                           = var.tags

  dynamic "replica" {
    for_each = { for r in var.replica : r.region => r }
    content {
      region     = replica.value.region
      kms_key_id = replica.value.kms_key_id
    }
  }

  lifecycle {
    precondition {
      condition     = var.kms_key_id != null || var.use_aws_managed_key
      error_message = "Set kms_key_id to a customer-managed KMS key ARN, ID, or alias, or set use_aws_managed_key=true to use the AWS-managed aws/secretsmanager key."
    }

    precondition {
      condition     = !(var.secret_value != null && var.secret_binary != null)
      error_message = "Set either secret_value or secret_binary for this secret, not both."
    }

    precondition {
      condition     = var.rotation_lambda_arn == null || var.rotation_rules != null
      error_message = "Set rotation_rules (automatically_after_days or schedule_expression) when rotation_lambda_arn is provided."
    }
  }
}

resource "aws_secretsmanager_secret_version" "this" {
  count = var.create && (var.secret_value != null || var.secret_binary != null) ? 1 : 0

  secret_id      = aws_secretsmanager_secret.this[0].id
  secret_string  = var.secret_value
  secret_binary  = var.secret_binary
  version_stages = var.version_stages
}

resource "aws_secretsmanager_secret_rotation" "this" {
  count = var.create && var.rotation_lambda_arn != null ? 1 : 0

  secret_id           = aws_secretsmanager_secret.this[0].id
  rotation_lambda_arn = var.rotation_lambda_arn
  rotate_immediately  = var.rotate_immediately

  rotation_rules {
    automatically_after_days = var.rotation_rules.automatically_after_days
    duration                 = var.rotation_rules.duration
    schedule_expression      = var.rotation_rules.schedule_expression
  }
}

resource "aws_secretsmanager_secret_policy" "this" {
  count = var.create && var.resource_policy != null ? 1 : 0

  secret_arn          = aws_secretsmanager_secret.this[0].arn
  policy              = var.resource_policy
  block_public_policy = var.block_public_policy
}
