# -----------------------------------------------------------------------------
# Module: network-inspection  (runs in the NETWORK account)
# Hub-and-spoke: Transit Gateway + centralized Inspection VPC with AWS Network
# Firewall. ALL north-south (egress) and east-west (spoke-to-spoke) traffic is
# forced through the firewall. Default posture: deny; explicit allow only.
#
# Traffic path (egress):  spoke -> TGW (spoke RT 0/0) -> inspection TGW subnet
#   -> firewall endpoint (same AZ) -> firewall subnet -> NAT GW -> IGW
# Return path: IGW -> public subnet RT (10/8 -> firewall endpoint) -> firewall
#   -> TGW -> spoke. Appliance mode keeps flows symmetric across AZs.
# -----------------------------------------------------------------------------

data "aws_caller_identity" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  az_index   = { for i, az in var.azs : az => i }

  tgw_subnets    = { for az, i in local.az_index : az => cidrsubnet(var.inspection_vpc_cidr, 6, i) }
  fw_subnets     = { for az, i in local.az_index : az => cidrsubnet(var.inspection_vpc_cidr, 6, 4 + i) }
  public_subnets = { for az, i in local.az_index : az => cidrsubnet(var.inspection_vpc_cidr, 4, 4 + i) }

  # AZ -> firewall VPC endpoint ID
  fw_endpoints = {
    for s in aws_networkfirewall_firewall.this.firewall_status[0].sync_states :
    s.availability_zone => s.attachment[0].endpoint_id
  }

  east_west_rules = join("\n", [
    for i, r in var.east_west_allow :
    "pass tcp ${r.source_cidr} any -> ${r.destination_cidr} ${r.port} (msg:\"${r.description}\"; flow:to_server; sid:${1000 + i}; rev:1;)"
  ])
}

# --- KMS for firewall + logs -------------------------------------------------
data "aws_iam_policy_document" "kms" {
  #checkov:skip=CKV_AWS_109:Key policies require Resource "*" (refers to the key itself).
  #checkov:skip=CKV_AWS_111:Key policies require Resource "*" (refers to the key itself).
  #checkov:skip=CKV_AWS_356:Key policies require Resource "*" (refers to the key itself).
  statement {
    sid       = "AccountAdmin"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.account_id}:root"]
    }
  }
  statement {
    sid       = "CloudWatchLogs"
    actions   = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
    resources = ["*"]
    principals {
      type        = "Service"
      identifiers = ["logs.${var.region}.amazonaws.com"]
    }
    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${var.region}:${local.account_id}:log-group:*"]
    }
  }
}

resource "aws_kms_key" "network" {
  description             = "${var.name_prefix} network inspection key"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.kms.json
  tags                    = var.tags
}

# --- Transit Gateway ------------------------------------------------------------
resource "aws_ec2_transit_gateway" "this" {
  description                     = "${var.name_prefix} hub TGW"
  amazon_side_asn                 = var.tgw_asn
  default_route_table_association = "disable"
  default_route_table_propagation = "disable"
  # Zero-trust: every spoke attachment is explicitly accepted by the network
  # account (see workload-vpc accepter); RAM share is org-only as well.
  auto_accept_shared_attachments = "disable"
  dns_support                    = "enable"
  vpn_ecmp_support               = "enable"
  tags                           = merge(var.tags, { Name = "${var.name_prefix}-tgw" })
}

resource "aws_ec2_transit_gateway_route_table" "spokes" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id
  tags               = merge(var.tags, { Name = "${var.name_prefix}-tgw-rt-spokes" })
}

resource "aws_ec2_transit_gateway_route_table" "inspection" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id
  tags               = merge(var.tags, { Name = "${var.name_prefix}-tgw-rt-inspection" })
}

resource "aws_ram_resource_share" "tgw" {
  name                      = "${var.name_prefix}-tgw-share"
  allow_external_principals = false
  tags                      = var.tags
}

resource "aws_ram_resource_association" "tgw" {
  resource_arn       = aws_ec2_transit_gateway.this.arn
  resource_share_arn = aws_ram_resource_share.tgw.arn
}

resource "aws_ram_principal_association" "org" {
  principal          = var.organization_arn
  resource_share_arn = aws_ram_resource_share.tgw.arn
}

# --- Inspection VPC -------------------------------------------------------------
resource "aws_vpc" "inspection" {
  cidr_block           = var.inspection_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(var.tags, { Name = "${var.name_prefix}-inspection-vpc" })
}

resource "aws_default_security_group" "inspection" {
  vpc_id = aws_vpc.inspection.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-inspection-default-sg-deny-all" })
}

resource "aws_subnet" "tgw" {
  for_each          = local.tgw_subnets
  vpc_id            = aws_vpc.inspection.id
  availability_zone = each.key
  cidr_block        = each.value
  tags              = merge(var.tags, { Name = "${var.name_prefix}-insp-tgw-${each.key}", Tier = "tgw" })
}

resource "aws_subnet" "firewall" {
  for_each          = local.fw_subnets
  vpc_id            = aws_vpc.inspection.id
  availability_zone = each.key
  cidr_block        = each.value
  tags              = merge(var.tags, { Name = "${var.name_prefix}-insp-fw-${each.key}", Tier = "firewall" })
}

resource "aws_subnet" "public" {
  for_each                = local.public_subnets
  vpc_id                  = aws_vpc.inspection.id
  availability_zone       = each.key
  cidr_block              = each.value
  map_public_ip_on_launch = false
  tags                    = merge(var.tags, { Name = "${var.name_prefix}-insp-public-${each.key}", Tier = "public-nat" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.inspection.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-igw" })
}

resource "aws_eip" "nat" {
  for_each = local.public_subnets
  domain   = "vpc"
  tags     = merge(var.tags, { Name = "${var.name_prefix}-nat-eip-${each.key}" })
}

resource "aws_nat_gateway" "this" {
  for_each      = local.public_subnets
  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.public[each.key].id
  tags          = merge(var.tags, { Name = "${var.name_prefix}-nat-${each.key}" })
  depends_on    = [aws_internet_gateway.this]
}

# Flow logs
resource "aws_cloudwatch_log_group" "flow" {
  name              = "/${var.name_prefix}/vpc-flow/inspection"
  retention_in_days = var.log_retention_days
  kms_key_id        = aws_kms_key.network.arn
  tags              = var.tags
}

data "aws_iam_policy_document" "flow_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

resource "aws_iam_role" "flow" {
  name               = "${var.name_prefix}-inspection-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.flow_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "flow" {
  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
    resources = ["${aws_cloudwatch_log_group.flow.arn}:*"]
  }
}

resource "aws_iam_role_policy" "flow" {
  name   = "write-flow-logs"
  role   = aws_iam_role.flow.id
  policy = data.aws_iam_policy_document.flow.json
}

resource "aws_flow_log" "inspection" {
  vpc_id                   = aws_vpc.inspection.id
  traffic_type             = "ALL"
  log_destination_type     = "cloud-watch-logs"
  log_destination          = aws_cloudwatch_log_group.flow.arn
  iam_role_arn             = aws_iam_role.flow.arn
  max_aggregation_interval = 60
  tags                     = var.tags
}

# --- AWS Network Firewall -------------------------------------------------------
resource "aws_networkfirewall_rule_group" "egress_domains" {
  capacity = 100
  name     = "${var.name_prefix}-egress-domain-allowlist"
  type     = "STATEFUL"

  encryption_configuration {
    key_id = aws_kms_key.network.arn
    type   = "CUSTOMER_KMS"
  }

  rule_group {
    # Gotcha: HOME_NET defaults to the inspection VPC CIDR - it must include the spokes.
    rule_variables {
      ip_sets {
        key = "HOME_NET"
        ip_set {
          definition = var.spoke_supernets
        }
      }
    }
    rules_source {
      rules_source_list {
        generated_rules_type = "ALLOWLIST"
        target_types         = ["TLS_SNI", "HTTP_HOST"]
        targets              = var.allowed_egress_domains
      }
    }
    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }
  tags = var.tags
}

resource "aws_networkfirewall_rule_group" "east_west" {
  capacity = 100
  name     = "${var.name_prefix}-east-west-allow"
  type     = "STATEFUL"

  encryption_configuration {
    key_id = aws_kms_key.network.arn
    type   = "CUSTOMER_KMS"
  }

  rule_group {
    rules_source {
      rules_string = local.east_west_rules != "" ? local.east_west_rules : "alert tcp any any -> any any (msg:\"placeholder-no-east-west\"; flow:to_server; sid:999; rev:1;)"
    }
    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }
  tags = var.tags
}

resource "aws_networkfirewall_firewall_policy" "this" {
  name = "${var.name_prefix}-inspection-policy"

  encryption_configuration {
    key_id = aws_kms_key.network.arn
    type   = "CUSTOMER_KMS"
  }

  firewall_policy {
    stateless_default_actions          = ["aws:forward_to_sfe"]
    stateless_fragment_default_actions = ["aws:forward_to_sfe"]
    stateful_default_actions           = ["aws:drop_established", "aws:alert_established"]

    stateful_engine_options {
      rule_order = "STRICT_ORDER"
    }

    stateful_rule_group_reference {
      priority     = 100
      resource_arn = aws_networkfirewall_rule_group.east_west.arn
    }

    stateful_rule_group_reference {
      priority     = 200
      resource_arn = aws_networkfirewall_rule_group.egress_domains.arn
    }
  }
  tags = var.tags
}

resource "aws_networkfirewall_firewall" "this" {
  name                              = "${var.name_prefix}-inspection-fw"
  vpc_id                            = aws_vpc.inspection.id
  firewall_policy_arn               = aws_networkfirewall_firewall_policy.this.arn
  delete_protection                 = true
  subnet_change_protection          = true
  firewall_policy_change_protection = false # changes flow through CI/CD only: SCP denies network-firewall:Update*/Delete*/Associate* to all non-pipeline principals

  encryption_configuration {
    key_id = aws_kms_key.network.arn
    type   = "CUSTOMER_KMS"
  }

  dynamic "subnet_mapping" {
    for_each = aws_subnet.firewall
    content {
      subnet_id = subnet_mapping.value.id
    }
  }
  tags = var.tags
}

resource "aws_cloudwatch_log_group" "firewall" {
  for_each          = toset(["alert", "flow"])
  name              = "/${var.name_prefix}/network-firewall/${each.key}"
  retention_in_days = var.log_retention_days
  kms_key_id        = aws_kms_key.network.arn
  tags              = var.tags
}

resource "aws_networkfirewall_logging_configuration" "this" {
  firewall_arn = aws_networkfirewall_firewall.this.arn
  logging_configuration {
    log_destination_config {
      log_destination      = { logGroup = aws_cloudwatch_log_group.firewall["alert"].name }
      log_destination_type = "CloudWatchLogs"
      log_type             = "ALERT"
    }
    log_destination_config {
      log_destination      = { logGroup = aws_cloudwatch_log_group.firewall["flow"].name }
      log_destination_type = "CloudWatchLogs"
      log_type             = "FLOW"
    }
  }
}

# --- Route tables -----------------------------------------------------------------
resource "aws_route_table" "tgw" {
  for_each = local.tgw_subnets
  vpc_id   = aws_vpc.inspection.id
  tags     = merge(var.tags, { Name = "${var.name_prefix}-rt-insp-tgw-${each.key}" })
}

resource "aws_route" "tgw_to_firewall" {
  for_each               = local.tgw_subnets
  route_table_id         = aws_route_table.tgw[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  vpc_endpoint_id        = local.fw_endpoints[each.key]
}

resource "aws_route_table_association" "tgw" {
  for_each       = local.tgw_subnets
  subnet_id      = aws_subnet.tgw[each.key].id
  route_table_id = aws_route_table.tgw[each.key].id
}

resource "aws_route_table" "firewall" {
  for_each = local.fw_subnets
  vpc_id   = aws_vpc.inspection.id
  tags     = merge(var.tags, { Name = "${var.name_prefix}-rt-insp-fw-${each.key}" })
}

resource "aws_route" "firewall_to_nat" {
  for_each               = local.fw_subnets
  route_table_id         = aws_route_table.firewall[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[each.key].id
}

resource "aws_route" "firewall_to_tgw" {
  for_each = {
    for pair in setproduct(keys(local.fw_subnets), var.spoke_supernets) : "${pair[0]}|${pair[1]}" => { az = pair[0], cidr = pair[1] }
  }
  route_table_id         = aws_route_table.firewall[each.value.az].id
  destination_cidr_block = each.value.cidr
  transit_gateway_id     = aws_ec2_transit_gateway.this.id
  depends_on             = [aws_ec2_transit_gateway_vpc_attachment.inspection]
}

resource "aws_route_table_association" "firewall" {
  for_each       = local.fw_subnets
  subnet_id      = aws_subnet.firewall[each.key].id
  route_table_id = aws_route_table.firewall[each.key].id
}

resource "aws_route_table" "public" {
  for_each = local.public_subnets
  vpc_id   = aws_vpc.inspection.id
  tags     = merge(var.tags, { Name = "${var.name_prefix}-rt-insp-public-${each.key}" })
}

resource "aws_route" "public_to_igw" {
  for_each               = local.public_subnets
  route_table_id         = aws_route_table.public[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route" "public_return_via_firewall" {
  for_each = {
    for pair in setproduct(keys(local.public_subnets), var.spoke_supernets) : "${pair[0]}|${pair[1]}" => { az = pair[0], cidr = pair[1] }
  }
  route_table_id         = aws_route_table.public[each.value.az].id
  destination_cidr_block = each.value.cidr
  vpc_endpoint_id        = local.fw_endpoints[each.value.az]
}

resource "aws_route_table_association" "public" {
  for_each       = local.public_subnets
  subnet_id      = aws_subnet.public[each.key].id
  route_table_id = aws_route_table.public[each.key].id
}

# --- TGW attachment for inspection VPC ---------------------------------------
resource "aws_ec2_transit_gateway_vpc_attachment" "inspection" {
  transit_gateway_id                              = aws_ec2_transit_gateway.this.id
  vpc_id                                          = aws_vpc.inspection.id
  subnet_ids                                      = [for s in aws_subnet.tgw : s.id]
  appliance_mode_support                          = "enable"
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false
  tags                                            = merge(var.tags, { Name = "${var.name_prefix}-tgw-att-inspection" })
}

resource "aws_ec2_transit_gateway_route_table_association" "inspection" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.inspection.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.inspection.id
}

# Spokes send EVERYTHING (internet + other spokes) to inspection.
resource "aws_ec2_transit_gateway_route" "spokes_default" {
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.inspection.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spokes.id
}
