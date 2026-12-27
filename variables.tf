variable "create" {
  type        = bool
  default     = true
  nullable    = false
  description = "Whether to create the secret. Set to false to skip creation while leaving the module call in place."
}

variable "name" {
  type        = string
  nullable    = false
  description = "Friendly name of the secret. 1 to 512 characters: uppercase, lowercase, digits, and any of /_+=.@- are accepted."

  validation {
    condition     = length(var.name) >= 1 && length(var.name) <= 512
    error_message = "Set name to a string between 1 and 512 characters."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9/_+=.@-]+$", var.name))
    error_message = "Set name to a value matching ^[a-zA-Z0-9/_+=.@-]+$ (no spaces or other punctuation)."
  }
}

variable "description" {
  type        = string
  default     = null
  description = "Human-readable description of the secret. Null disables it."
}

variable "kms_key_id" {
  type        = string
  default     = null
  description = "ARN, key ID, or alias of the customer-managed KMS key used to encrypt the secret. Set to null only if use_aws_managed_key is true, in which case AWS uses aws/secretsmanager."
}

variable "use_aws_managed_key" {
  type        = bool
  default     = false
  nullable    = false
  description = "Opt-in flag required when kms_key_id is null. Confirms that the caller intends to use the AWS-managed aws/secretsmanager key instead of a customer-managed key."
}

variable "recovery_window_in_days" {
  type        = number
  default     = 30
  nullable    = false
  description = "Number of days Secrets Manager waits before permanently deleting the secret. Accepts 0 (force delete, no recovery) or 7 to 30 inclusive."

  validation {
    condition     = var.recovery_window_in_days == 0 || (var.recovery_window_in_days >= 7 && var.recovery_window_in_days <= 30)
    error_message = "Set recovery_window_in_days to 0 (force delete) or a value between 7 and 30."
  }
}

variable "secret_value" {
  type        = string
  default     = null
  sensitive   = true
  description = "Initial plaintext value stored in the secret. Written once on create. Subsequent rotations are expected to go through the rotation Lambda or an out-of-band write. Mutually exclusive with secret_binary."
}

variable "secret_binary" {
  type        = string
  default     = null
  sensitive   = true
  description = "Initial base64-encoded binary value stored in the secret. Written once on create. Mutually exclusive with secret_value."
}

variable "version_stages" {
  type        = list(string)
  default     = null
  description = "Staging labels applied to the initial secret version. Null leaves AWS to apply AWSCURRENT automatically. If set, must include AWSCURRENT."
}

variable "rotation_lambda_arn" {
  type        = string
  default     = null
  description = "ARN of the Lambda function that rotates the secret. Null disables automatic rotation."
}

variable "rotate_immediately" {
  type        = bool
  default     = true
  nullable    = false
  description = "When rotation is enabled, whether Secrets Manager rotates the secret on create. When false, rotation starts at the next scheduled window."
}

variable "rotation_rules" {
  type = object({
    automatically_after_days = optional(number)
    duration                 = optional(string)
    schedule_expression      = optional(string)
  })
  default     = null
  description = "Rotation schedule. Required when rotation_lambda_arn is set. Supply either automatically_after_days (integer) or schedule_expression (cron or rate)."

  validation {
    condition     = var.rotation_rules == null || try(var.rotation_rules.automatically_after_days != null || var.rotation_rules.schedule_expression != null, false)
    error_message = "Set rotation_rules.automatically_after_days or rotation_rules.schedule_expression when rotation_rules is provided."
  }
}

variable "replica" {
  type = list(object({
    region     = string
    kms_key_id = optional(string)
  }))
  default     = []
  nullable    = false
  description = "List of regions to replicate the secret to. Each entry needs a region and may supply a customer-managed KMS key id for that region. An empty list disables replication."

  validation {
    condition     = length(distinct([for r in var.replica : r.region])) == length(var.replica)
    error_message = "Each replica.region must be unique."
  }
}

variable "force_overwrite_replica_secret" {
  type        = bool
  default     = false
  nullable    = false
  description = "Whether to overwrite an existing secret with the same name in a replica region. Leave false unless you know the destination name is unused or safe to replace."
}

variable "resource_policy" {
  type        = string
  default     = null
  description = "JSON resource policy attached to the secret. Null disables attachment of a module-managed policy."
}

variable "block_public_policy" {
  type        = bool
  default     = true
  nullable    = false
  description = "Whether Secrets Manager rejects the resource policy if Zelkova detects broad public access. Defaults to true (safe). Only set to false if your policy intentionally permits broader principals and you have reviewed the implications."
}

variable "tags" {
  type        = map(string)
  default     = {}
  nullable    = false
  description = "Tags to apply to the secret."
}
