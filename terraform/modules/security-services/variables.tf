variable "name_prefix" {
  description = "Prefix applied to named resources."
  type        = string
}

variable "region" {
  description = "Home region."
  type        = string
}

variable "organization_root_id" {
  description = "Organization root ID (r-xxxx) for the Security Hub configuration policy."
  type        = string
}

variable "disabled_control_ids" {
  description = "Security Hub control IDs intentionally disabled (must be documented with a risk acceptance)."
  type        = list(string)
  default     = []
}

variable "alert_emails" {
  description = "Email endpoints for the security alert topic (subscriptions require confirmation)."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
