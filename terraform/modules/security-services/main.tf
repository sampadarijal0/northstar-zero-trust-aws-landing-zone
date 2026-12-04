# -----------------------------------------------------------------------------
# Module: security-services
#   aws.management -> delegates administration to the Security Tooling account
#   aws (default)  -> Security Tooling (Audit) account: GuardDuty, Security Hub
#                     central configuration, IAM Access Analyzer, alert routing
# -----------------------------------------------------------------------------

data "aws_caller_identity" "security" {}

locals {
  security_account_id = data.aws_caller_identity.security.account_id
  standards = [
    "arn:aws:securityhub:${var.region}::standards/aws-foundational-security-best-practices/v/1.0.0",
    "arn:aws:securityhub:${var.region}::standards/cis-aws-foundations-benchmark/v/3.0.0",
  ]
  guardduty_features = toset([
    "S3_DATA_EVENTS", "EKS_AUDIT_LOGS", "EBS_MALWARE_PROTECTION", "RDS_LOGIN_EVENTS", "LAMBDA_NETWORK_LOGS",
  ])
}

# --- Delegated administration (management account) --------------------------
resource "aws_guardduty_organization_admin_account" "this" {
  provider         = aws.management
  admin_account_id = local.security_account_id
  # Enable GuardDuty in the admin account first, so the designation does not race the detector create.
  depends_on = [aws_guardduty_detector.this]
}

resource "aws_securityhub_organization_admin_account" "this" {
  provider         = aws.management
  admin_account_id = local.security_account_id
  # Enable Security Hub in the admin account first (designation would otherwise auto-enable it and conflict).
  depends_on = [aws_securityhub_account.this]
}

resource "aws_organizations_delegated_administrator" "access_analyzer" {
  provider          = aws.management
  account_id        = local.security_account_id
  service_principal = "access-analyzer.amazonaws.com"
}

# --- GuardDuty ----------------------------------------------------------------
resource "aws_guardduty_detector" "this" {
  enable                       = true
  finding_publishing_frequency = "FIFTEEN_MINUTES"
  tags                         = var.tags
}

resource "aws_guardduty_detector_feature" "this" {
  for_each    = local.guardduty_features
  detector_id = aws_guardduty_detector.this.id
  name        = each.key
  status      = "ENABLED"
}

resource "aws_guardduty_detector_feature" "runtime" {
  detector_id = aws_guardduty_detector.this.id
  name        = "RUNTIME_MONITORING"
  status      = "ENABLED"

  additional_configuration {
    name   = "EKS_ADDON_MANAGEMENT"
    status = "ENABLED"
  }
  additional_configuration {
    name   = "ECS_FARGATE_AGENT_MANAGEMENT"
    status = "ENABLED"
  }
  additional_configuration {
    name   = "EC2_AGENT_MANAGEMENT"
    status = "ENABLED"
  }
}

resource "aws_guardduty_organization_configuration" "this" {
  detector_id                      = aws_guardduty_detector.this.id
  auto_enable_organization_members = "ALL"
  depends_on                       = [aws_guardduty_organization_admin_account.this]
}

resource "aws_guardduty_organization_configuration_feature" "this" {
  for_each    = local.guardduty_features
  detector_id = aws_guardduty_detector.this.id
  name        = each.key
  auto_enable = "ALL"
  depends_on  = [aws_guardduty_organization_configuration.this]
}

resource "aws_guardduty_organization_configuration_feature" "runtime" {
  detector_id = aws_guardduty_detector.this.id
  name        = "RUNTIME_MONITORING"
  auto_enable = "ALL"

  additional_configuration {
    name        = "EKS_ADDON_MANAGEMENT"
    auto_enable = "ALL"
  }
  additional_configuration {
    name        = "ECS_FARGATE_AGENT_MANAGEMENT"
    auto_enable = "ALL"
  }
  additional_configuration {
    name        = "EC2_AGENT_MANAGEMENT"
    auto_enable = "ALL"
  }
  depends_on = [aws_guardduty_organization_configuration.this]
}

# --- Security Hub (central configuration) ------------------------------------
resource "aws_securityhub_account" "this" {
  enable_default_standards  = false
  control_finding_generator = "SECURITY_CONTROL"
  auto_enable_controls      = true
}

resource "aws_securityhub_finding_aggregator" "this" {
  # ALL_REGIONS gives visibility into "shadow" activity in regions the SCP blocks.
  linking_mode = "ALL_REGIONS"
  depends_on   = [aws_securityhub_organization_admin_account.this]
}

resource "aws_securityhub_organization_configuration" "this" {
  auto_enable           = false
  auto_enable_standards = "NONE"
  organization_configuration {
    configuration_type = "CENTRAL"
  }
  depends_on = [aws_securityhub_finding_aggregator.this]
}

resource "aws_securityhub_configuration_policy" "fsi_baseline" {
  name        = "${var.name_prefix}-fsi-baseline"
  description = "Northstar financial-services baseline: AWS FSBP + CIS 3.0 for every account"

  configuration_policy {
    service_enabled       = true
    enabled_standard_arns = local.standards
    security_controls_configuration {
      disabled_control_identifiers = var.disabled_control_ids
    }
  }

  depends_on = [aws_securityhub_organization_configuration.this]
}

resource "aws_securityhub_configuration_policy_association" "root" {
  target_id = var.organization_root_id
  policy_id = aws_securityhub_configuration_policy.fsi_baseline.id
}

# --- IAM Access Analyzer (organization zone of trust) -----------------------
resource "aws_accessanalyzer_analyzer" "org" {
  analyzer_name = "${var.name_prefix}-org-external-access"
  type          = "ORGANIZATION"
  tags          = var.tags
  depends_on    = [aws_organizations_delegated_administrator.access_analyzer]
}

# --- Alert routing: high/critical findings -> encrypted SNS ------------------
data "aws_iam_policy_document" "alerts_kms" {
  #checkov:skip=CKV_AWS_109:Key policies require Resource "*" (refers to the key itself).
  #checkov:skip=CKV_AWS_111:Key policies require Resource "*" (refers to the key itself).
  #checkov:skip=CKV_AWS_356:Key policies require Resource "*" (refers to the key itself).
  statement {
    sid       = "AccountAdmin"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.security_account_id}:root"]
    }
  }
  statement {
    sid       = "EventBridgePublish"
    actions   = ["kms:GenerateDataKey*", "kms:Decrypt"]
    resources = ["*"]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com", "cloudwatch.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.security_account_id]
    }
  }
}

resource "aws_kms_key" "alerts" {
  description             = "${var.name_prefix} security alerts SNS key"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.alerts_kms.json
  tags                    = var.tags
}

resource "aws_sns_topic" "security_alerts" {
  name              = "${var.name_prefix}-security-alerts"
  kms_master_key_id = aws_kms_key.alerts.arn
  tags              = var.tags
}

data "aws_iam_policy_document" "security_alerts" {
  statement {
    sid       = "AllowEventBridge"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.security_alerts.arn]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.security_account_id]
    }
  }
}

resource "aws_sns_topic_policy" "security_alerts" {
  arn    = aws_sns_topic.security_alerts.arn
  policy = data.aws_iam_policy_document.security_alerts.json
}

resource "aws_sns_topic_subscription" "email" {
  for_each  = toset(var.alert_emails)
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_cloudwatch_event_rule" "high_findings" {
  name        = "${var.name_prefix}-high-severity-findings"
  description = "GuardDuty severity >= 7 and Security Hub HIGH/CRITICAL new findings"
  event_pattern = jsonencode({
    "$or" = [
      {
        source        = ["aws.guardduty"]
        "detail-type" = ["GuardDuty Finding"]
        detail        = { severity = [{ numeric = [">=", 7] }] }
      },
      {
        source        = ["aws.securityhub"]
        "detail-type" = ["Security Hub Findings - Imported"]
        detail = {
          findings = {
            Severity    = { Label = ["HIGH", "CRITICAL"] }
            Workflow    = { Status = ["NEW"] }
            RecordState = ["ACTIVE"]
          }
        }
      }
    ]
  })
  tags = var.tags
}

resource "aws_cloudwatch_event_target" "high_findings_sns" {
  rule      = aws_cloudwatch_event_rule.high_findings.name
  target_id = "sns"
  arn       = aws_sns_topic.security_alerts.arn
}
