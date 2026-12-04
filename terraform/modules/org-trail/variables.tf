variable "name_prefix" {
  description = "Prefix applied to named resources."
  type        = string
}

variable "region" {
  description = "Home region."
  type        = string
}

variable "trail_name" {
  description = "Organization trail name."
  type        = string
}

variable "log_bucket_name" {
  description = "Log archive bucket name."
  type        = string
}

variable "log_kms_key_arn" {
  description = "Log archive KMS key ARN."
  type        = string
}

variable "cloudwatch_retention_days" {
  description = "Retention for the CloudWatch Logs copy of the trail."
  type        = number
  default     = 365

  validation {
    condition     = var.cloudwatch_retention_days >= 365
    error_message = "Keep at least 365 days of searchable audit logs."
  }
}

variable "alarm_sns_topic_arns" {
  description = "SNS topics notified by security baseline alarms."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
