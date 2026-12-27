output "arn" {
  description = "ARN of the secret. Null when create is false."
  value       = try(aws_secretsmanager_secret.this[0].arn, null)
}

output "id" {
  description = "ID of the secret (equivalent to the ARN). Null when create is false."
  value       = try(aws_secretsmanager_secret.this[0].id, null)
}

output "name" {
  description = "Friendly name of the secret. Null when create is false."
  value       = try(aws_secretsmanager_secret.this[0].name, null)
}

output "version_id" {
  description = "Version ID of the initial value stored in the secret. Null when no value was written."
  value       = try(aws_secretsmanager_secret_version.this[0].version_id, null)
}

output "replica_status" {
  description = "Per-region replication status, keyed by region. Empty when replication is disabled."
  value       = { for r in try(aws_secretsmanager_secret.this[0].replica, []) : r.region => r.status }
}

output "rotation_enabled" {
  description = "Whether automatic rotation is wired up for this secret."
  value       = length(aws_secretsmanager_secret_rotation.this) > 0
}
