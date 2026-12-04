output "vpc_id" {
  description = "Spoke VPC ID."
  value       = aws_vpc.this.id
}

output "attachment_id" {
  description = "TGW attachment ID."
  value       = aws_ec2_transit_gateway_vpc_attachment.this.id
}

output "subnet_cidrs" {
  description = "Computed subnet plan."
  value = {
    app  = local.app_subnets
    data = local.data_subnets
    tgw  = local.tgw_subnets
  }
}

output "default_route_target_is_tgw" {
  description = "True when the spoke default route targets the shared TGW."
  value       = aws_route.default_to_tgw.transit_gateway_id == var.transit_gateway_id && aws_route.default_to_tgw.destination_cidr_block == "0.0.0.0/0"
}
