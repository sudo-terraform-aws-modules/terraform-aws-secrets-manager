# Changelog

All notable changes to this module are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the module uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-27

### Added

- Initial release of the module.
- `aws_secretsmanager_secret` with customer-managed KMS enforcement. Callers must either pass `kms_key_id` or explicitly opt in to the AWS-managed `aws/secretsmanager` key via `use_aws_managed_key = true`.
- Optional initial `aws_secretsmanager_secret_version` populated from `secret_value` or `secret_binary`. The two are mutually exclusive.
- Optional `aws_secretsmanager_secret_rotation` wired to a caller-supplied Lambda ARN with typed `rotation_rules`.
- Optional cross-region replication via the `replica` input (list of region and KMS key).
- Optional `aws_secretsmanager_secret_policy` with `block_public_policy` defaulting to `true`.
- Validations for name (length and character set), recovery window (0 or 7..30), rotation rule shape, and unique replica regions.
- Secure defaults: 30-day recovery window, Zelkova public-policy block on, rotation opt-in only.

[1.0.0]: https://github.com/sudo-terraform-aws-modules/terraform-aws-secrets-manager/releases/tag/v1.0.0
