output "organization_ous" {
  description = "Organizational units managed by Terraform."
  value       = module.org_governance.ou_ids
}

output "log_bucket" {
  description = "Immutable organization log bucket."
  value       = module.log_archive.bucket_name
}

output "security_alerts_topic" {
  description = "Central high-severity alert topic."
  value       = module.security_services.security_alerts_topic_arn
}

output "transit_gateway_id" {
  description = "Hub Transit Gateway."
  value       = module.network.transit_gateway_id
}

output "network_subnet_plan" {
  description = "Inspection VPC subnet plan."
  value       = module.network.subnet_cidrs
}

output "payments_prod_subnet_plan" {
  description = "payments-prod spoke subnet plan."
  value       = module.payments_prod_vpc.subnet_cidrs
}
