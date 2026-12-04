variable "name_prefix" {
  description = "Prefix applied to named resources."
  type        = string
}

variable "home_region" {
  description = "Control Tower home region."
  type        = string
}

variable "allowed_regions" {
  description = "Regions where regional services may be used."
  type        = list(string)

  validation {
    condition     = alltrue([for r in var.allowed_regions : can(regex("^eu-", r))])
    error_message = "Only EU regions are permitted for Northstar (data residency)."
  }
}

variable "additional_exempt_role_arns" {
  description = "Extra principal ARN patterns exempt from guardrails (e.g. the security pipeline role)."
  type        = list(string)
  default     = []
}

variable "enable_control_tower_controls" {
  description = "Enable Control Tower controls on the Workloads OU (requires an existing Control Tower landing zone)."
  type        = bool
  default     = true
}

variable "control_tower_control_ids" {
  description = "Control Tower control identifiers to enable on the Workloads OU."
  type        = list(string)
  default = [
    "AWS-GR_RESTRICT_ROOT_USER_ACCESS_KEYS",
    "AWS-GR_ENCRYPTED_VOLUMES",
    "AWS-GR_RDS_INSTANCE_PUBLIC_ACCESS_CHECK",
    "AWS-GR_S3_BUCKET_PUBLIC_READ_PROHIBITED",
  ]
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
