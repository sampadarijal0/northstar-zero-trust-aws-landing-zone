variable "name_prefix" {
  description = "Prefix applied to named resources."
  type        = string
}

variable "region" {
  description = "Home region."
  type        = string
}

variable "management_account_id" {
  description = "Management account ID (owner of the organization trail)."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.management_account_id))
    error_message = "management_account_id must be a 12-digit AWS account ID."
  }
}

variable "organization_id" {
  description = "AWS Organizations ID (o-xxxxxxxxxx)."
  type        = string

  validation {
    condition     = can(regex("^o-[a-z0-9]{10,32}$", var.organization_id))
    error_message = "organization_id must look like o-xxxxxxxxxx."
  }
}

variable "org_trail_name" {
  description = "Name of the organization CloudTrail that writes into this bucket."
  type        = string
}

variable "log_reader_account_ids" {
  description = "Accounts (e.g. security tooling) allowed to decrypt logs for investigation."
  type        = list(string)
  default     = []
}

variable "object_lock_mode" {
  description = "Object Lock mode. COMPLIANCE for production (cannot be shortened by anyone)."
  type        = string
  default     = "COMPLIANCE"

  validation {
    condition     = contains(["COMPLIANCE", "GOVERNANCE"], var.object_lock_mode)
    error_message = "object_lock_mode must be COMPLIANCE or GOVERNANCE."
  }
}

variable "object_lock_days" {
  description = "Default WORM retention in days."
  type        = number
  default     = 365

  validation {
    condition     = var.object_lock_days >= 365
    error_message = "Financial-services baseline requires at least 365 days of immutable log retention."
  }
}

variable "log_expiration_days" {
  description = "Days after which log objects expire (must exceed object lock retention)."
  type        = number
  default     = 3650
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
