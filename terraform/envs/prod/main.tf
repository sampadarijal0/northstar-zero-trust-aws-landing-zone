# =============================================================================
# Northstar Digital Financial Services - Zero-Trust AWS Landing Zone (prod)
# Fictional company, Frankfurt (eu-central-1). Portfolio project.
# =============================================================================

locals {
  org_trail_name = "${var.name_prefix}-org-trail"
}

module "org_governance" {
  source    = "../../modules/org-governance"
  providers = { aws = aws.management }

  name_prefix     = var.name_prefix
  home_region     = var.region
  allowed_regions = var.allowed_regions
}

module "log_archive" {
  source    = "../../modules/log-archive"
  providers = { aws = aws.log_archive }

  name_prefix            = var.name_prefix
  region                 = var.region
  management_account_id  = var.accounts.management
  organization_id        = module.org_governance.organization_id
  org_trail_name         = local.org_trail_name
  log_reader_account_ids = [var.accounts.security]
  object_lock_mode       = "COMPLIANCE"
  object_lock_days       = var.object_lock_days
}

module "security_services" {
  source = "../../modules/security-services"
  providers = {
    aws            = aws.security
    aws.management = aws.management
  }

  name_prefix          = var.name_prefix
  region               = var.region
  organization_root_id = module.org_governance.root_id
  alert_emails         = var.alert_emails
}

module "org_trail" {
  source    = "../../modules/org-trail"
  providers = { aws = aws.management }

  name_prefix     = var.name_prefix
  region          = var.region
  trail_name      = local.org_trail_name
  log_bucket_name = module.log_archive.bucket_name
  log_kms_key_arn = module.log_archive.kms_key_arn

  # Management-account alert topic (CloudWatch alarms cannot target the security account's topic directly).
  alarm_sns_topic_arns = [module.identity.break_glass_alert_topic_arn]
}

module "identity" {
  source = "../../modules/identity"
  providers = {
    aws           = aws.management
    aws.us_east_1 = aws.management_us_east_1
  }

  name_prefix       = var.name_prefix
  break_glass_users = var.break_glass_users
  alert_emails      = var.alert_emails

  permission_sets = {
    SecurityAuditor = {
      description         = "Read-only security investigation across all accounts"
      session_duration    = "PT4H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/SecurityAudit", "arn:aws:iam::aws:policy/job-function/ViewOnlyAccess"]
    }
    NetworkAdmin = {
      description         = "Network engineering in the Network account"
      session_duration    = "PT2H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/job-function/NetworkAdministrator"]
    }
    PlatformEngineer = {
      description         = "Workload platform engineering (no IAM user/key creation)"
      session_duration    = "PT2H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/PowerUserAccess"]
      inline_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid      = "DenySecurityBaselineTampering"
          Effect   = "Deny"
          Action   = ["cloudtrail:*", "guardduty:*", "securityhub:*", "network-firewall:*", "kms:ScheduleKeyDeletion", "kms:DisableKey", "kms:PutKeyPolicy", "kms:CreateGrant", "kms:RevokeGrant"]
          Resource = "*"
        }]
      })
    }
    ReadOnly = {
      description         = "Read-only for auditors and engineers"
      session_duration    = "PT8H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
  }

  account_assignments = [
    { group = "AWS-SecOps", permission_set = "SecurityAuditor", account_id = var.accounts.security },
    { group = "AWS-SecOps", permission_set = "SecurityAuditor", account_id = var.accounts.log_archive },
    { group = "AWS-SecOps", permission_set = "SecurityAuditor", account_id = var.accounts.payments_prod },
    { group = "AWS-NetEng", permission_set = "NetworkAdmin", account_id = var.accounts.network },
    { group = "AWS-Platform-Payments", permission_set = "PlatformEngineer", account_id = var.accounts.payments_prod },
    { group = "AWS-Auditors", permission_set = "ReadOnly", account_id = var.accounts.payments_prod },
  ]
}

module "network" {
  source    = "../../modules/network-inspection"
  providers = { aws = aws.network }

  name_prefix      = var.name_prefix
  region           = var.region
  azs              = var.azs
  organization_arn = "arn:aws:organizations::${var.accounts.management}:organization/${module.org_governance.organization_id}"
  spoke_supernets  = ["10.0.0.0/8"]

  allowed_egress_domains = [
    ".amazonaws.com",
    "api.stripe.com",    # fictional payment partner integration
    ".swift.com",        # SWIFT messaging endpoints
    "api.bundesbank.de", # reference-rate feeds (illustrative)
  ]

  east_west_allow = [
    { source_cidr = "10.10.0.0/16", destination_cidr = "10.20.0.0/16", port = 443, description = "payments-prod to shared-services API" },
  ]
}

module "payments_prod_vpc" {
  source = "../../modules/workload-vpc"
  providers = {
    aws         = aws.payments_prod
    aws.network = aws.network
  }

  name_prefix               = var.name_prefix
  workload_name             = "payments-prod"
  vpc_cidr                  = "10.10.0.0/16"
  azs                       = var.azs
  transit_gateway_id        = module.network.transit_gateway_id
  spokes_route_table_id     = module.network.spokes_route_table_id
  inspection_route_table_id = module.network.inspection_route_table_id
  flow_log_bucket_arn       = module.log_archive.bucket_arn
}
