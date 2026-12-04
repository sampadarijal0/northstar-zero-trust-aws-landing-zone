# -----------------------------------------------------------------------------
# Module: workload-vpc
#   aws (default)  -> WORKLOAD account: private-only spoke VPC, no IGW/NAT
#                     (SCP also denies IGW creation), default route -> TGW
#   aws.network    -> NETWORK account: TGW route-table association/propagation
# -----------------------------------------------------------------------------

locals {
  az_index = { for i, az in var.azs : az => i }

  # /16 spoke: app /20s, data /20s, tgw /28s at the top of the range
  app_subnets  = { for az, i in local.az_index : az => cidrsubnet(var.vpc_cidr, 4, i) }
  data_subnets = { for az, i in local.az_index : az => cidrsubnet(var.vpc_cidr, 4, 4 + i) }
  tgw_subnets  = { for az, i in local.az_index : az => cidrsubnet(var.vpc_cidr, 12, 4080 + i) }
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(var.tags, { Name = "${var.name_prefix}-${var.workload_name}-vpc" })
}

resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-${var.workload_name}-default-sg-deny-all" })
}

resource "aws_subnet" "app" {
  for_each          = local.app_subnets
  vpc_id            = aws_vpc.this.id
  availability_zone = each.key
  cidr_block        = each.value
  tags              = merge(var.tags, { Name = "${var.workload_name}-app-${each.key}", Tier = "app" })
}

resource "aws_subnet" "data" {
  for_each          = local.data_subnets
  vpc_id            = aws_vpc.this.id
  availability_zone = each.key
  cidr_block        = each.value
  tags              = merge(var.tags, { Name = "${var.workload_name}-data-${each.key}", Tier = "data" })
}

resource "aws_subnet" "tgw" {
  for_each          = local.tgw_subnets
  vpc_id            = aws_vpc.this.id
  availability_zone = each.key
  cidr_block        = each.value
  tags              = merge(var.tags, { Name = "${var.workload_name}-tgw-${each.key}", Tier = "tgw" })
}

resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  transit_gateway_id                              = var.transit_gateway_id
  vpc_id                                          = aws_vpc.this.id
  subnet_ids                                      = [for s in aws_subnet.tgw : s.id]
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false
  tags                                            = merge(var.tags, { Name = "${var.name_prefix}-tgw-att-${var.workload_name}" })
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.workload_name}-rt-private" })
}

resource "aws_route" "default_to_tgw" {
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.transit_gateway_id
  depends_on             = [aws_ec2_transit_gateway_vpc_attachment_accepter.this]
}

resource "aws_route_table_association" "app" {
  for_each       = aws_subnet.app
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "data" {
  for_each       = aws_subnet.data
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

# Data tier NACL: only app tier may reach database ports.
resource "aws_network_acl" "data" {
  vpc_id     = aws_vpc.this.id
  subnet_ids = [for s in aws_subnet.data : s.id]

  dynamic "ingress" {
    for_each = { for i, c in values(local.app_subnets) : i => c }
    content {
      rule_no    = 100 + ingress.key
      protocol   = "tcp"
      action     = "allow"
      cidr_block = ingress.value
      from_port  = var.data_port
      to_port    = var.data_port
    }
  }

  egress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 1024
    to_port    = 65535
  }

  tags = merge(var.tags, { Name = "${var.workload_name}-nacl-data" })
}

# Flow logs to the central log archive bucket (cross-account S3 delivery).
resource "aws_flow_log" "this" {
  vpc_id                   = aws_vpc.this.id
  traffic_type             = "ALL"
  log_destination_type     = "s3"
  log_destination          = "${var.flow_log_bucket_arn}/vpc-flow/${var.workload_name}/"
  max_aggregation_interval = 60
  tags                     = var.tags
}

# --- Network account side ---------------------------------------------------------
# Explicit acceptance: the TGW does not auto-accept shared attachments.
resource "aws_ec2_transit_gateway_vpc_attachment_accepter" "this" {
  provider                                        = aws.network
  transit_gateway_attachment_id                   = aws_ec2_transit_gateway_vpc_attachment.this.id
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false
  tags                                            = merge(var.tags, { Name = "${var.name_prefix}-tgw-att-${var.workload_name}" })
}

resource "aws_ec2_transit_gateway_route_table_association" "this" {
  provider                       = aws.network
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment_accepter.this.id
  transit_gateway_route_table_id = var.spokes_route_table_id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "this" {
  provider                       = aws.network
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment_accepter.this.id
  transit_gateway_route_table_id = var.inspection_route_table_id
}
