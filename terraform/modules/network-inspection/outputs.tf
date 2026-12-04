output "transit_gateway_id" {
  description = "Transit Gateway ID."
  value       = aws_ec2_transit_gateway.this.id
  # Spoke accounts can only attach once the TGW is shared to the organization.
  depends_on = [aws_ram_resource_association.tgw, aws_ram_principal_association.org]
}

output "spokes_route_table_id" {
  description = "TGW route table that spoke attachments associate with."
  value       = aws_ec2_transit_gateway_route_table.spokes.id
}

output "inspection_route_table_id" {
  description = "TGW route table that spoke attachments propagate into."
  value       = aws_ec2_transit_gateway_route_table.inspection.id
}

output "inspection_vpc_id" {
  description = "Inspection VPC ID."
  value       = aws_vpc.inspection.id
}

output "firewall_arn" {
  description = "Network Firewall ARN."
  value       = aws_networkfirewall_firewall.this.arn
}

output "subnet_cidrs" {
  description = "Computed subnet plan (useful for review)."
  value = {
    tgw      = local.tgw_subnets
    firewall = local.fw_subnets
    public   = local.public_subnets
  }
}

output "tgw_settings" {
  description = "TGW segmentation settings."
  value = {
    default_association = aws_ec2_transit_gateway.this.default_route_table_association
    default_propagation = aws_ec2_transit_gateway.this.default_route_table_propagation
    auto_accept         = aws_ec2_transit_gateway.this.auto_accept_shared_attachments
  }
}

output "inspection_attachment_appliance_mode" {
  description = "Appliance mode on the inspection attachment."
  value       = aws_ec2_transit_gateway_vpc_attachment.inspection.appliance_mode_support
}

output "firewall_delete_protection" {
  description = "Network Firewall delete protection."
  value       = aws_networkfirewall_firewall.this.delete_protection
}

output "stateful_default_actions" {
  description = "Firewall policy stateful default actions."
  value       = aws_networkfirewall_firewall_policy.this.firewall_policy[0].stateful_default_actions
}

output "ram_external_principals_allowed" {
  description = "Whether the TGW share allows principals outside the organization."
  value       = aws_ram_resource_share.tgw.allow_external_principals
}
