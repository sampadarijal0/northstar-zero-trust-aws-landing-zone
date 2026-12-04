variable "name_prefix" {
  description = "Prefix applied to all named resources."
  type        = string
  default     = "northstar"
}

variable "region" {
  description = "Home region (Frankfurt)."
  type        = string
  default     = "eu-central-1"

  validation {
    condition     = var.region == "eu-central-1"
    error_message = "Northstar's landing zone home region is eu-central-1 (Frankfurt)."
  }
}

variable "allowed_regions" {
  description = "Regions permitted by the region-restriction SCP."
  type        = list(string)
  default     = ["eu-central-1", "eu-central-2"]
}

variable "azs" {
  description = "AZs used by network components."
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b"]
}

variable "accounts" {
  description = "Account IDs vended by Control Tower Account Factory."
  type = object({
    management    = string
    log_archive   = string
    security      = string
    network       = string
    payments_prod = string
  })

  validation {
    condition     = alltrue([for id in values(var.accounts) : can(regex("^[0-9]{12}$", id))])
    error_message = "All account IDs must be 12 digits."
  }
}

variable "deployment_role_name" {
  description = "Role assumed in member accounts by the pipeline."
  type        = string
  default     = "northstar-security-pipeline"
}

variable "alert_emails" {
  description = "Security operations email endpoints."
  type        = list(string)
  default     = []
}

variable "break_glass_users" {
  description = "Break-glass IAM user names."
  type        = list(string)
  default     = ["northstar-breakglass-01", "northstar-breakglass-02"]
}

variable "object_lock_days" {
  description = "WORM retention for organization logs."
  type        = number
  default     = 365
}
