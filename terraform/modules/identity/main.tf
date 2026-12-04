# -----------------------------------------------------------------------------
# Module: identity  (runs in the MANAGEMENT account)
# Workforce access = external IdP (e.g. Microsoft Entra ID) -> SAML + SCIM ->
# IAM Identity Center. Users never get long-lived AWS credentials.
# Break-glass = two IAM users in the management account, hardware MFA,
# credentials sealed offline, every sign-in triggers an alert.
# -----------------------------------------------------------------------------

data "aws_ssoadmin_instances" "this" {}

locals {
  instance_arn      = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]

  managed_attachments = merge([
    for ps_name, ps in var.permission_sets : {
      for arn in ps.managed_policy_arns : "${ps_name}|${arn}" => { ps = ps_name, arn = arn }
    }
  ]...)

  assignments = {
    for a in var.account_assignments : "${a.group}|${a.permission_set}|${a.account_id}" => a
  }

  idp_groups = toset([for a in var.account_assignments : a.group])
}

# --- Permission sets ------------------------------------------------------------
resource "aws_ssoadmin_permission_set" "this" {
  for_each         = var.permission_sets
  name             = each.key
  description      = each.value.description
  instance_arn     = local.instance_arn
  session_duration = each.value.session_duration
  tags             = var.tags
}

resource "aws_ssoadmin_managed_policy_attachment" "this" {
  for_each           = local.managed_attachments
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.ps].arn
  managed_policy_arn = each.value.arn
}

resource "aws_ssoadmin_permission_set_inline_policy" "this" {
  for_each           = { for k, v in var.permission_sets : k => v if v.inline_policy != null }
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.key].arn
  inline_policy      = each.value.inline_policy
}

# --- Groups synchronised from the external IdP via SCIM ---------------------
data "aws_identitystore_group" "this" {
  for_each          = local.idp_groups
  identity_store_id = local.identity_store_id

  alternate_identifier {
    unique_attribute {
      attribute_path  = "DisplayName"
      attribute_value = each.value
    }
  }
}

resource "aws_ssoadmin_account_assignment" "this" {
  for_each           = local.assignments
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn
  principal_id       = data.aws_identitystore_group.this[each.value.group].group_id
  principal_type     = "GROUP"
  target_id          = each.value.account_id
  target_type        = "AWS_ACCOUNT"
}

# --- Break-glass ----------------------------------------------------------------
resource "aws_iam_group" "break_glass" {
  name = "${var.name_prefix}-break-glass"
}

resource "aws_iam_group_policy_attachment" "break_glass_admin" {
  #checkov:skip=CKV_AWS_274:Break-glass is the documented emergency exception; usage is MFA-gated and alerted.
  group      = aws_iam_group.break_glass.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

data "aws_iam_policy_document" "require_mfa" {
  statement {
    sid         = "DenyEverythingWithoutMfa"
    effect      = "Deny"
    not_actions = ["iam:ChangePassword", "iam:GetUser", "iam:ListMFADevices", "iam:ListVirtualMFADevices", "iam:EnableMFADevice", "sts:GetSessionToken"]
    resources   = ["*"]
    condition {
      test     = "BoolIfExists"
      variable = "aws:MultiFactorAuthPresent"
      values   = ["false"]
    }
  }
  statement {
    sid       = "DenyAccessKeys"
    effect    = "Deny"
    actions   = ["iam:CreateAccessKey"]
    resources = ["*"]
  }
}

resource "aws_iam_group_policy" "break_glass_guardrails" {
  name   = "require-mfa-no-keys"
  group  = aws_iam_group.break_glass.name
  policy = data.aws_iam_policy_document.require_mfa.json
}

resource "aws_iam_user" "break_glass" {
  #checkov:skip=CKV_AWS_273:Break-glass IAM users are the only intentional exception to SSO-only access.
  for_each      = toset(var.break_glass_users)
  name          = each.value
  force_destroy = false
  tags          = merge(var.tags, { Purpose = "break-glass", CredentialCustody = "dual-control-safe" })
}

resource "aws_iam_user_group_membership" "break_glass" {
  for_each = aws_iam_user.break_glass
  user     = each.value.name
  groups   = [aws_iam_group.break_glass.name]
}

# Alert on ANY break-glass activity (console sign-in or API call).
resource "aws_cloudwatch_event_rule" "break_glass_used" {
  name        = "${var.name_prefix}-break-glass-used"
  description = "Any sign-in or API call by a break-glass identity"
  event_pattern = jsonencode({
    "detail-type" = ["AWS Console Sign In via CloudTrail", "AWS API Call via CloudTrail"]
    detail = {
      userIdentity = {
        type     = ["IAMUser"]
        userName = var.break_glass_users
      }
    }
  })
  tags = var.tags
}

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "bg_kms" {
  #checkov:skip=CKV_AWS_109:Key policies require Resource "*" (refers to the key itself).
  #checkov:skip=CKV_AWS_111:Key policies require Resource "*" (refers to the key itself).
  #checkov:skip=CKV_AWS_356:Key policies require Resource "*" (refers to the key itself).
  statement {
    sid       = "AccountAdmin"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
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
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_kms_key" "break_glass_alerts" {
  description             = "${var.name_prefix} break-glass alert topic key"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.bg_kms.json
  tags                    = var.tags
}

resource "aws_sns_topic" "break_glass_alerts" {
  name              = "${var.name_prefix}-break-glass-alerts"
  kms_master_key_id = aws_kms_key.break_glass_alerts.arn
  tags              = var.tags
}

data "aws_iam_policy_document" "break_glass_alerts" {
  statement {
    sid       = "AllowEventBridge"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.break_glass_alerts.arn]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_cloudwatch_event_rule.break_glass_used.arn]
    }
  }
  statement {
    sid       = "AllowCloudWatchAlarms"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.break_glass_alerts.arn]
    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_sns_topic_policy" "break_glass_alerts" {
  arn    = aws_sns_topic.break_glass_alerts.arn
  policy = data.aws_iam_policy_document.break_glass_alerts.json
}

resource "aws_sns_topic_subscription" "break_glass_email" {
  for_each  = toset(var.alert_emails)
  topic_arn = aws_sns_topic.break_glass_alerts.arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_cloudwatch_event_target" "break_glass_used" {
  rule      = aws_cloudwatch_event_rule.break_glass_used.name
  target_id = "break-glass-alerts"
  arn       = aws_sns_topic.break_glass_alerts.arn
}

# --- us-east-1 forwarding (closes verification finding V9) ----------------------
# IAM is a global service: IAM API calls and many console sign-ins are recorded
# in us-east-1. Forward matching events to the home-region default bus so the
# rule above (and its SNS target) sees them.
data "aws_region" "home" {}

resource "aws_cloudwatch_event_rule" "break_glass_used_us_east_1" {
  provider      = aws.us_east_1
  name          = "${var.name_prefix}-break-glass-used-fwd"
  description   = "Forward break-glass activity recorded in us-east-1 to the home region"
  event_pattern = aws_cloudwatch_event_rule.break_glass_used.event_pattern
  tags          = var.tags
}

data "aws_iam_policy_document" "events_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_iam_role" "events_forwarder" {
  name               = "${var.name_prefix}-break-glass-event-forwarder"
  assume_role_policy = data.aws_iam_policy_document.events_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "events_forwarder" {
  statement {
    actions   = ["events:PutEvents"]
    resources = ["arn:aws:events:${data.aws_region.home.region}:${data.aws_caller_identity.current.account_id}:event-bus/default"]
  }
}

resource "aws_iam_role_policy" "events_forwarder" {
  name   = "put-events-home-region"
  role   = aws_iam_role.events_forwarder.id
  policy = data.aws_iam_policy_document.events_forwarder.json
}

resource "aws_cloudwatch_event_target" "break_glass_forward" {
  provider  = aws.us_east_1
  rule      = aws_cloudwatch_event_rule.break_glass_used_us_east_1.name
  target_id = "home-region-bus"
  arn       = "arn:aws:events:${data.aws_region.home.region}:${data.aws_caller_identity.current.account_id}:event-bus/default"
  role_arn  = aws_iam_role.events_forwarder.arn
}
