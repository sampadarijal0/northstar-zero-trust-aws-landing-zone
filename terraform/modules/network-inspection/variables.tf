variable "name_prefix" {
  description = "Prefix applied to named resources."
  type        = string
}

variable "region" {
  description = "Home region."
  type        = string
}

variable "azs" {
  description = "Availability zones for the inspection VPC (2 for cost, 3 for maximum resilience)."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2 && length(var.azs) <= 3
    error_message = "Use 2 or 3 AZs."
  }
}

variable "inspection_vpc_cidr" {
  description = "Inspection VPC CIDR (/22). Uses CGNAT space so it never collides with spokes."
  type        = string
  default     = "100.64.0.0/22"

  validation {
    condition     = can(cidrhost(var.inspection_vpc_cidr, 0)) && endswith(var.inspection_vpc_cidr, "/22")
    error_message = "inspection_vpc_cidr must be a valid /22."
  }
}

variable "spoke_supernets" {
  description = "Aggregate CIDRs of all spoke VPCs."
  type        = list(string)
  default     = ["10.0.0.0/8"]
}

variable "tgw_asn" {
  description = "Amazon side ASN for the Transit Gateway."
  type        = number
  default     = 64512
}

variable "organization_arn" {
  description = "Organization ARN used for the RAM share."
  type        = string
}

variable "allowed_egress_domains" {
  description = "FQDN allowlist for egress (leading dot = include subdomains)."
  type        = list(string)
  default     = [".amazonaws.com", ".github.com", "api.github.com", ".docker.io", "registry.terraform.io"]
}

variable "east_west_allow" {
  description = "Explicit spoke-to-spoke TCP allow rules (everything else is dropped)."
  type = list(object({
    source_cidr      = string
    destination_cidr = string
    port             = number
    description      = string
  }))
  default = []
}

variable "log_retention_days" {
  description = "Retention for flow and firewall logs."
  type        = number
  default     = 365
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
