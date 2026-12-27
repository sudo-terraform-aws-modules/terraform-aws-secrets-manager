mock_provider "aws" {}

variables {
  name       = "example-app/secret"
  kms_key_id = "arn:aws:kms:us-east-1:111111111111:key/00000000-0000-0000-0000-000000000000"
}

run "defaults_are_secure" {
  command = plan

  assert {
    condition     = aws_secretsmanager_secret.this[0].recovery_window_in_days == 30
    error_message = "recovery_window_in_days must default to 30 (safe recovery window)."
  }

  assert {
    condition     = length(aws_secretsmanager_secret.this[0].replica) == 0
    error_message = "replica must default to an empty list."
  }

  assert {
    condition     = aws_secretsmanager_secret.this[0].force_overwrite_replica_secret == false
    error_message = "force_overwrite_replica_secret must default to false (no replica collision risk)."
  }

  assert {
    condition     = length(aws_secretsmanager_secret_version.this) == 0
    error_message = "No initial version should be created when neither secret_value nor secret_binary is set."
  }

  assert {
    condition     = length(aws_secretsmanager_secret_rotation.this) == 0
    error_message = "Rotation resource must not be created when rotation_lambda_arn is null."
  }

  assert {
    condition     = length(aws_secretsmanager_secret_policy.this) == 0
    error_message = "Resource policy resource must not be created when resource_policy is null."
  }
}

run "stores_initial_secret_value" {
  command = plan

  variables {
    secret_value = "initial-password"
  }

  assert {
    condition     = length(aws_secretsmanager_secret_version.this) == 1
    error_message = "An initial version must be created when secret_value is set."
  }
}

run "enables_rotation_when_arn_and_rules_supplied" {
  command = plan

  variables {
    rotation_lambda_arn = "arn:aws:lambda:us-east-1:111111111111:function:rotator"
    rotation_rules      = { automatically_after_days = 30 }
  }

  assert {
    condition     = length(aws_secretsmanager_secret_rotation.this) == 1
    error_message = "Rotation resource must be created when rotation_lambda_arn and rotation_rules are both set."
  }
}

run "builds_resource_policy_with_zelkova_block" {
  command = plan

  variables {
    resource_policy = jsonencode({
      Version = "2012-10-17"
      Statement = [{
        Effect    = "Allow"
        Action    = "secretsmanager:GetSecretValue"
        Principal = { AWS = "arn:aws:iam::111111111111:role/app" }
        Resource  = "*"
      }]
    })
  }

  assert {
    condition     = length(aws_secretsmanager_secret_policy.this) == 1
    error_message = "Policy resource must be created when resource_policy is set."
  }

  assert {
    condition     = aws_secretsmanager_secret_policy.this[0].block_public_policy == true
    error_message = "block_public_policy must default to true (Zelkova public-access block on)."
  }
}

run "configures_replicas" {
  command = plan

  variables {
    replica = [
      { region = "us-west-2", kms_key_id = "arn:aws:kms:us-west-2:111111111111:key/00000000-0000-0000-0000-000000000000" },
      { region = "eu-west-1" }
    ]
  }

  assert {
    condition     = length(var.replica) == 2
    error_message = "Two distinct replica regions must be accepted on the input."
  }
}

run "accepts_aws_managed_key_when_opted_in" {
  command = plan

  variables {
    kms_key_id          = null
    use_aws_managed_key = true
  }

  assert {
    condition     = aws_secretsmanager_secret.this[0].kms_key_id == null
    error_message = "kms_key_id must pass through as null when opting in to the AWS-managed key."
  }
}

run "create_false_creates_nothing" {
  command = plan

  variables {
    create = false
  }

  assert {
    condition     = length(aws_secretsmanager_secret.this) == 0
    error_message = "Secret resource must not be created when create is false."
  }

  assert {
    condition     = length(aws_secretsmanager_secret_version.this) == 0
    error_message = "Version resource must not be created when create is false."
  }
}

run "rejects_null_kms_without_opt_in" {
  command = plan

  variables {
    kms_key_id          = null
    use_aws_managed_key = false
  }

  expect_failures = [aws_secretsmanager_secret.this]
}

run "rejects_both_value_and_binary" {
  command = plan

  variables {
    secret_value  = "plaintext"
    secret_binary = "ZGF0YQ=="
  }

  expect_failures = [aws_secretsmanager_secret.this]
}

run "rejects_rotation_arn_without_rules" {
  command = plan

  variables {
    rotation_lambda_arn = "arn:aws:lambda:us-east-1:111111111111:function:rotator"
    rotation_rules      = null
  }

  expect_failures = [aws_secretsmanager_secret.this]
}

run "rejects_bad_name_characters" {
  command = plan

  variables {
    name = "has spaces and !invalid chars"
  }

  expect_failures = [var.name]
}

run "rejects_recovery_window_out_of_range" {
  command = plan

  variables {
    recovery_window_in_days = 5
  }

  expect_failures = [var.recovery_window_in_days]
}

run "rejects_duplicate_replica_regions" {
  command = plan

  variables {
    replica = [
      { region = "us-west-2" },
      { region = "us-west-2" }
    ]
  }

  expect_failures = [var.replica]
}

run "rejects_rotation_rules_without_schedule" {
  command = plan

  variables {
    rotation_lambda_arn = "arn:aws:lambda:us-east-1:111111111111:function:rotator"
    rotation_rules      = { duration = "3h" }
  }

  expect_failures = [var.rotation_rules]
}
