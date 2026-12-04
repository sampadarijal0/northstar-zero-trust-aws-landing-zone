output "root_id" {
  description = "Organization root ID."
  value       = local.root_id
}

output "organization_id" {
  description = "Organization ID."
  value       = data.aws_organizations_organization.this.id
  depends_on  = [aws_ram_sharing_with_organization.this]
}

output "ou_ids" {
  description = "IDs of OUs managed by this module."
  value = merge(
    {
      infrastructure = aws_organizations_organizational_unit.infrastructure.id
      workloads      = aws_organizations_organizational_unit.workloads.id
      sandbox        = aws_organizations_organizational_unit.sandbox.id
      suspended      = aws_organizations_organizational_unit.suspended.id
    },
    { for k, v in aws_organizations_organizational_unit.workloads_env : "workloads_${lower(k)}" => v.id }
  )
}

output "scp_ids" {
  description = "Service control policy IDs keyed by name."
  value       = { for k, v in aws_organizations_policy.scp : k => v.id }
}

output "scp_content" {
  description = "Rendered SCP JSON keyed by name (used for review and tests)."
  value       = { for k, v in aws_organizations_policy.scp : k => v.content }
}
