variable "name_prefix" {
  description = "Prefix applied to named resources."
  type        = string
}

variable "permission_sets" {
  description = "IAM Identity Center permission sets."
  type = map(object({
    description         = string
    session_duration    = string
    managed_policy_arns = list(string)
    inline_policy       = optional(string)
  }))

  validation {
    condition = alltrue([
      for ps in values(var.permission_sets) : contains(["PT1H", "PT2H", "PT4H", "PT8H"], ps.session_duration)
    ])
    error_message = "session_duration must be one of PT1H, PT2H, PT4H, PT8H (short-lived sessions)."
  }
}

variable "account_assignments" {
  description = "IdP group -> permission set -> account mappings."
  type = list(object({
    group          = string
    permission_set = string
    account_id     = string
  }))
  default = []
}

variable "break_glass_users" {
  description = "Break-glass IAM user names (exactly two recommended)."
  type        = list(string)

  validation {
    condition     = length(var.break_glass_users) >= 1 && length(var.break_glass_users) <= 2
    error_message = "Provide one or two break-glass users."
  }
}

variable "alert_emails" {
  description = "Email endpoints notified on break-glass use (subscriptions require confirmation)."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
