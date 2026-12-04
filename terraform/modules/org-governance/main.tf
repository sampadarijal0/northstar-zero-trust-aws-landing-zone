# -----------------------------------------------------------------------------
# Module: org-governance  (runs in the MANAGEMENT account)
# Creates the OU structure that sits alongside the Control Tower-managed
# "Security" OU, the preventive guardrails (SCPs) and optional Control Tower
# controls. Accounts themselves are vended by Control Tower Account Factory.
# -----------------------------------------------------------------------------

data "aws_organizations_organization" "this" {}

locals {
  root_id = data.aws_organizations_organization.this.roots[0].id

  # Roles that must keep working even when guardrails deny everyone else.
  exempt_principal_arns = concat([
    "arn:aws:iam::*:role/AWSControlTowerExecution",
    # Security pipeline role assumed by CI/CD (GitHub OIDC) for baseline changes.
    "arn:aws:iam::*:role/${var.name_prefix}-security-pipeline",
  ], var.additional_exempt_role_arns)

  # Global / us-east-1-anchored services that must not be blocked by the
  # region restriction (based on the AWS documented SCP example).
  global_services = [
    "a4b:*", "access-analyzer:*", "account:*", "acm:*", "aws-marketplace-management:*",
    "aws-marketplace:*", "aws-portal:*", "budgets:*", "ce:*", "chime:*", "cloudfront:*",
    "config:*", "cur:*", "directconnect:*", "ec2:DescribeRegions", "ec2:DescribeTransitGateways",
    "ec2:DescribeVpnGateways", "fms:*", "globalaccelerator:*", "health:*",
    "iam:*", "importexport:*", "kms:*", "mobileanalytics:*", "networkmanager:*",
    "organizations:*", "pricing:*", "route53:*", "route53domains:*", "route53-recovery-cluster:*",
    "route53-recovery-control-config:*", "route53-recovery-readiness:*", "s3:GetAccountPublic*",
    "s3:ListAllMyBuckets", "s3:ListMultiRegionAccessPoints", "s3:PutAccountPublic*",
    "shield:*", "sso:*", "sts:*", "support:*", "trustedadvisor:*", "waf-regional:*",
    "waf:*", "wafv2:*", "wellarchitected:*",
  ]

  scps = {
    "deny-leave-org-and-root" = {
      description = "Prevent leaving the organization and any use of the root user in member accounts"
      targets     = ["root"]
      document = {
        Version = "2012-10-17"
        Statement = [
          { Sid = "DenyLeaveOrg", Effect = "Deny", Action = ["organizations:LeaveOrganization"], Resource = "*" },
          {
            Sid       = "DenyRootUser"
            Effect    = "Deny"
            Action    = "*"
            Resource  = "*"
            Condition = { ArnLike = { "aws:PrincipalArn" = ["arn:aws:iam::*:root"] } }
          },
        ]
      }
    }

    "region-restriction" = {
      description = "Data residency: restrict regional services to approved EU regions (GDPR / BaFin outsourcing requirements)"
      targets     = ["root"]
      document = {
        Version = "2012-10-17"
        Statement = [{
          Sid       = "DenyNonApprovedRegions"
          Effect    = "Deny"
          NotAction = local.global_services
          Resource  = "*"
          Condition = {
            StringNotEquals = { "aws:RequestedRegion" = var.allowed_regions }
            ArnNotLike      = { "aws:PrincipalArn" = local.exempt_principal_arns }
          }
        }]
      }
    }

    "protect-security-baseline" = {
      description = "Prevent tampering with logging, detection and network inspection controls"
      targets     = ["root"]
      document = {
        Version = "2012-10-17"
        Statement = [
          {
            Sid    = "ProtectSecurityServices"
            Effect = "Deny"
            Action = [
              "cloudtrail:StopLogging", "cloudtrail:DeleteTrail", "cloudtrail:UpdateTrail", "cloudtrail:PutEventSelectors",
              "guardduty:DeleteDetector", "guardduty:DisassociateFromAdministratorAccount", "guardduty:UpdateDetector",
              "guardduty:DeleteMembers", "guardduty:StopMonitoringMembers",
              "securityhub:DisableSecurityHub", "securityhub:DisassociateFromAdministratorAccount",
              "config:StopConfigurationRecorder", "config:DeleteConfigurationRecorder", "config:DeleteDeliveryChannel",
              "access-analyzer:DeleteAnalyzer", "ec2:DeleteFlowLogs",
              "network-firewall:Delete*", "network-firewall:Update*", "network-firewall:Associate*", "network-firewall:Disassociate*",
              "ec2:CreateTransitGatewayRoute", "ec2:DeleteTransitGatewayRoute", "ec2:ReplaceTransitGatewayRoute",
              "ec2:AssociateTransitGatewayRouteTable", "ec2:DisassociateTransitGatewayRouteTable",
              "ec2:EnableTransitGatewayRouteTablePropagation", "ec2:DisableTransitGatewayRouteTablePropagation",
            ]
            Resource  = "*"
            Condition = { ArnNotLike = { "aws:PrincipalArn" = local.exempt_principal_arns } }
          },
          {
            Sid       = "ProtectBaselineLogGroups"
            Effect    = "Deny"
            Action    = ["logs:DeleteLogGroup", "logs:DeleteLogStream", "logs:PutRetentionPolicy", "logs:DisassociateKmsKey"]
            Resource  = "arn:aws:logs:*:*:log-group:/${var.name_prefix}/*"
            Condition = { ArnNotLike = { "aws:PrincipalArn" = local.exempt_principal_arns } }
          },
          {
            Sid       = "ProtectLogArchiveBuckets"
            Effect    = "Deny"
            Action    = ["s3:PutBucketObjectLockConfiguration", "s3:DeleteBucketPolicy", "s3:PutBucketPolicy", "s3:PutLifecycleConfiguration"]
            Resource  = ["arn:aws:s3:::${var.name_prefix}-org-logs-*", "arn:aws:s3:::${var.name_prefix}-s3-access-logs-*"]
            Condition = { ArnNotLike = { "aws:PrincipalArn" = local.exempt_principal_arns } }
          },
        ]
      }
    }

    "workload-baseline" = {
      description = "Workload accounts: no IAM users/keys (federation only), IMDSv2 required, no public S3, encrypted EBS"
      targets     = ["workloads"]
      document = {
        Version = "2012-10-17"
        Statement = [
          {
            Sid       = "DenyLongLivedIamCredentials"
            Effect    = "Deny"
            Action    = ["iam:CreateUser", "iam:CreateAccessKey", "iam:CreateLoginProfile"]
            Resource  = "*"
            Condition = { ArnNotLike = { "aws:PrincipalArn" = local.exempt_principal_arns } }
          },
          {
            Sid       = "RequireImdsV2"
            Effect    = "Deny"
            Action    = "ec2:RunInstances"
            Resource  = "arn:aws:ec2:*:*:instance/*"
            Condition = { StringNotEquals = { "ec2:MetadataHttpTokens" = "required" } }
          },
          {
            Sid       = "DenyUnencryptedEbs"
            Effect    = "Deny"
            Action    = "ec2:CreateVolume"
            Resource  = "*"
            Condition = { Bool = { "ec2:Encrypted" = "false" } }
          },
          {
            Sid       = "DenyS3PublicAccessChanges"
            Effect    = "Deny"
            Action    = ["s3:PutAccountPublicAccessBlock", "s3:DeleteAccountPublicAccessBlock"]
            Resource  = "*"
            Condition = { ArnNotLike = { "aws:PrincipalArn" = local.exempt_principal_arns } }
          },
          {
            Sid       = "DenyIgwOutsideNetworkAccount"
            Effect    = "Deny"
            Action    = ["ec2:CreateInternetGateway", "ec2:AttachInternetGateway", "ec2:CreateEgressOnlyInternetGateway"]
            Resource  = "*"
            Condition = { ArnNotLike = { "aws:PrincipalArn" = local.exempt_principal_arns } }
          },
        ]
      }
    }

    "deny-all-suspended" = {
      description = "Quarantine: deny everything in suspended accounts"
      targets     = ["suspended"]
      document = {
        Version   = "2012-10-17"
        Statement = [{ Sid = "DenyAll", Effect = "Deny", Action = "*", Resource = "*" }]
      }
    }
  }

  ou_targets = {
    root      = local.root_id
    workloads = aws_organizations_organizational_unit.workloads.id
    suspended = aws_organizations_organizational_unit.suspended.id
  }

  scp_attachments = merge([
    for name, scp in local.scps : {
      for t in scp.targets : "${name}:${t}" => { policy = name, target = t }
    }
  ]...)
}

# --- Enable RAM sharing inside the organization (needed for the TGW share) ---
resource "aws_ram_sharing_with_organization" "this" {}

# --- Organizational units -----------------------------------------------------
resource "aws_organizations_organizational_unit" "infrastructure" {
  name      = "Infrastructure"
  parent_id = local.root_id
  tags      = var.tags
}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = local.root_id
  tags      = var.tags
}

resource "aws_organizations_organizational_unit" "workloads_env" {
  for_each  = toset(["Prod", "NonProd"])
  name      = each.key
  parent_id = aws_organizations_organizational_unit.workloads.id
  tags      = var.tags
}

resource "aws_organizations_organizational_unit" "sandbox" {
  name      = "Sandbox"
  parent_id = local.root_id
  tags      = var.tags
}

resource "aws_organizations_organizational_unit" "suspended" {
  name      = "Suspended"
  parent_id = local.root_id
  tags      = var.tags
}

# --- Service control policies ------------------------------------------------
resource "aws_organizations_policy" "scp" {
  for_each    = local.scps
  name        = "${var.name_prefix}-${each.key}"
  description = each.value.description
  type        = "SERVICE_CONTROL_POLICY"
  content     = jsonencode(each.value.document)
  tags        = var.tags
}

resource "aws_organizations_policy_attachment" "scp" {
  for_each  = local.scp_attachments
  policy_id = aws_organizations_policy.scp[each.value.policy].id
  target_id = local.ou_targets[each.value.target]
}

# --- Control Tower detective/preventive controls (optional) -----------------
resource "aws_controltower_control" "this" {
  for_each           = var.enable_control_tower_controls ? toset(var.control_tower_control_ids) : toset([])
  control_identifier = "arn:aws:controltower:${var.home_region}::control/${each.key}"
  target_identifier  = aws_organizations_organizational_unit.workloads.arn
}
