variable "name_prefix" {
  description = "Prefix applied to named resources."
  type        = string
}

variable "workload_name" {
  description = "Short workload name (e.g. payments-prod)."
  type        = string
}

variable "vpc_cidr" {
  description = "Spoke VPC CIDR (/16 inside the spoke supernet)."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && endswith(var.vpc_cidr, "/16") && startswith(var.vpc_cidr, "10.")
    error_message = "Spoke VPCs must be /16 ranges inside 10.0.0.0/8."
  }
}

variable "azs" {
  description = "Availability zones."
  type        = list(string)
}

variable "transit_gateway_id" {
  description = "Shared Transit Gateway ID."
  type        = string
}

variable "spokes_route_table_id" {
  description = "TGW route table to associate with."
  type        = string
}

variable "inspection_route_table_id" {
  description = "TGW route table to propagate into."
  type        = string
}

variable "flow_log_bucket_arn" {
  description = "Central log bucket ARN for VPC flow logs."
  type        = string
}

variable "data_port" {
  description = "Database port allowed from app tier to data tier."
  type        = number
  default     = 5432
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
