variable "frontend_log_group_name" {
  description = "CloudWatch Log Group name for SSM Session Manager logs"
  type        = string
  default     = ""
}

variable "frontend_cw_logs_bucket_name" {
  description = "S3 bucket name in destination account to store CloudWatch Logs (via Firehose). Must be a valid S3 bucket name: lowercase letters, numbers and hyphens only."
  type        = string
  default     = ""

  validation {
    condition     = length(regexall("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.frontend_cw_logs_bucket_name)) > 0
    error_message = "Invalid S3 bucket name: must be 3-63 characters, lowercase letters, numbers and hyphens only; cannot start or end with a hyphen."
  }
}

variable "backend_log_group_name" {
  description = "CloudWatch Log Group name for SSM Session Manager logs"
  type        = string
  default     = ""
}

variable "backend_cw_logs_bucket_name" {
  description = "S3 bucket name in destination account to store CloudWatch Logs (via Firehose). Must be a valid S3 bucket name: lowercase letters, numbers and hyphens only."
  type        = string
  default     = ""

  validation {
    condition     = length(regexall("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.backend_cw_logs_bucket_name)) > 0
    error_message = "Invalid S3 bucket name: must be 3-63 characters, lowercase letters, numbers and hyphens only; cannot start or end with a hyphen."
  }
}

variable "instance_role_name" {
  description = "Name of the EC2 instance IAM role (instance profile) to attach SSM CloudWatch logging policy to in the source account. Leave empty to skip automatic attachment."
  type        = string
  default     = ""
}

variable "force_destroy_bucket" {
  description = "Whether to force destroy the S3 bucket (useful for teardown)"
  type        = bool
  default     = false
}

variable "firehose_buffer_size_mb" {
  description = "Buffer size in MB for Kinesis Firehose S3 buffering"
  type        = number
  default     = 5
}

variable "firehose_buffer_interval_seconds" {
  description = "Buffer interval in seconds for Kinesis Firehose S3 buffering"
  type        = number
  default     = 300
}

variable "create_bucket" {
  description = "Whether Terraform should create the S3 bucket. Set to false to use an existing bucket (must set cw_logs_bucket_name)."
  type        = bool
  default     = true
}

variable "frontend_account_id" {
  description = "Account ID of the source account (where CloudWatch Logs live) used to allow PutSubscriptionFilter on the Log Destination."
  type        = string
  default     = ""
}

variable "backend_account_id" {
  description = "Account ID of the source account (where CloudWatch Logs live) used to allow PutSubscriptionFilter on the Log Destination."
  type        = string
  default     = ""
}

# variable "dest_region" {
#   description = "AWS region for the destination resources (S3, KMS, Firehose)"
#   type        = string
#   default     = ""
# }

# variable "source_region" {
#   description = "AWS region where CloudWatch Logs are generated (source account)"
#   type        = string
#   default     = ""
# }
