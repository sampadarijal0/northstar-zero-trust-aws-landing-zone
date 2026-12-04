# Checkov Skip Register

Every suppressed Checkov finding, with the justification written next to the code.
Generated from `evidence/logs/<run>/checkov/results_json.json` - do not edit by hand.

| Check | Resource | File | Justification |
|---|---|---|---|
| CKV2_AWS_62 | `module.log_archive.aws_s3_bucket.access_logs` | `/modules/log-archive/main.tf` | Event notifications not required for access logs. |
| CKV2_AWS_62 | `module.log_archive.aws_s3_bucket.logs` | `/modules/log-archive/main.tf` | Downstream SIEM ingestion uses CloudTrail -> CloudWatch / Security Lake, not S3 events. |
| CKV_AWS_109 | `module.identity.aws_iam_policy_document.bg_kms` | `/modules/identity/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_109 | `module.log_archive.aws_iam_policy_document.kms` | `/modules/log-archive/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_109 | `module.network.aws_iam_policy_document.kms` | `/modules/network-inspection/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_109 | `module.org_trail.aws_iam_policy_document.cwl_kms` | `/modules/org-trail/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_109 | `module.security_services.aws_iam_policy_document.alerts_kms` | `/modules/security-services/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_111 | `module.identity.aws_iam_policy_document.bg_kms` | `/modules/identity/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_111 | `module.log_archive.aws_iam_policy_document.kms` | `/modules/log-archive/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_111 | `module.network.aws_iam_policy_document.kms` | `/modules/network-inspection/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_111 | `module.org_trail.aws_iam_policy_document.cwl_kms` | `/modules/org-trail/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_111 | `module.security_services.aws_iam_policy_document.alerts_kms` | `/modules/security-services/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_144 | `module.log_archive.aws_s3_bucket.access_logs` | `/modules/log-archive/main.tf` | Data residency - logs must stay in eu-central-1 (see docs/known-limitations.md). |
| CKV_AWS_144 | `module.log_archive.aws_s3_bucket.logs` | `/modules/log-archive/main.tf` | Data residency - replication to a second EU region is a Phase 2 decision (docs/known-limitations.md). |
| CKV_AWS_145 | `module.log_archive.aws_s3_bucket.access_logs` | `/modules/log-archive/main.tf` | S3 server access logging only supports SSE-S3 on the target bucket. |
| CKV_AWS_18 | `module.log_archive.aws_s3_bucket.access_logs` | `/modules/log-archive/main.tf` | This IS the access-log target; logging it to itself would loop. |
| CKV_AWS_252 | `module.org_trail.aws_cloudtrail.org` | `/modules/org-trail/main.tf` | Per-file SNS delivery notifications are noise; alerting is done via EventBridge/Security Hub. |
| CKV_AWS_273 | `module.identity.aws_iam_user.break_glass["northstar-breakglass-01"]` | `/modules/identity/main.tf` | Break-glass IAM users are the only intentional exception to SSO-only access. |
| CKV_AWS_273 | `module.identity.aws_iam_user.break_glass["northstar-breakglass-02"]` | `/modules/identity/main.tf` | Break-glass IAM users are the only intentional exception to SSO-only access. |
| CKV_AWS_274 | `module.identity.aws_iam_group_policy_attachment.break_glass_admin` | `/modules/identity/main.tf` | Break-glass is the documented emergency exception; usage is MFA-gated and alerted. |
| CKV_AWS_356 | `module.identity.aws_iam_policy_document.bg_kms` | `/modules/identity/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_356 | `module.log_archive.aws_iam_policy_document.kms` | `/modules/log-archive/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_356 | `module.network.aws_iam_policy_document.kms` | `/modules/network-inspection/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_356 | `module.org_trail.aws_iam_policy_document.cwl_kms` | `/modules/org-trail/main.tf` | Key policies require Resource "*" (refers to the key itself). |
| CKV_AWS_356 | `module.security_services.aws_iam_policy_document.alerts_kms` | `/modules/security-services/main.tf` | Key policies require Resource "*" (refers to the key itself). |

Total suppressed: 25
