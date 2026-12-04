# Security Assessment: Control Coverage & Gaps

**Scope:** Terraform in `terraform/` at the commit recorded in `EVIDENCE.md`.
**Basis:** static analysis (Checkov, TFLint), mocked control tests, the guardrail PoC, manual review and independent verification.
**Out of scope:** runtime behaviour in AWS (nothing is deployed), workload application security, and the Entra ID configuration.

## 1. Regulatory context (verified 2026-12-04)

- **DORA** (Regulation (EU) 2022/2554) has applied directly since **17 January 2025**.
- BaFin repealed **ZAIT** (IT requirements for payment and e-money institutions) on **16 January 2025** to avoid double regulation. For Northstar, a payment institution, DORA is therefore the primary ICT framework.
- **BAIT** is being repealed in stages and goes away completely at the end of **31 December 2026**.

Source: [Deutsche Bundesbank, BAIT/DORA](https://www.bundesbank.de/en/tasks/banking-supervision/individual-aspects/risk-management/bait/bait-dora-741194).

> This is a technical control mapping, **not legal advice**. A DORA compliance opinion needs the institution's own ICT risk framework, policies and processes, most of which are organisational rather than technical.

## 2. DORA mapping (technical controls only)

| DORA article (topic) | Requirement (paraphrased) | Landing-zone control | Evidence | Coverage |
|---|---|---|---|---|
| Art. 8 (Identification) | Identify and classify ICT assets and dependencies | Account/OU structure; mandatory tags (`DataClassification`, `CostCenter`) via provider default tags | `providers.tf` | Partial: no asset inventory service (Config aggregator) yet |
| Art. 9 (Protection & prevention) | Access control, least privilege, strong authentication, encryption, network segmentation | Identity Center with short sessions; SCPs; KMS CMKs with rotation; TLS-only buckets; TGW segmentation and default-deny firewall | tests `identity_controls`, `network_inspection`, `immutable_logging` | **Strong** |
| Art. 10 (Detection) | Detect anomalous activity promptly | GuardDuty (all plans, org-wide); Security Hub FSBP + CIS; 7 CIS alarms; High/Critical → SNS | test `detection_services` | Strong: alert *routing to a SOC process* is customer-owned |
| Art. 11 (Response & recovery) | Response procedures, containment | Suspended OU (deny-all) for quarantine; break-glass | test `suspended_ou_denies_everything` | Partial: no automated containment runbooks (backlog B4) |
| Art. 12 (Backup, restoration; logs) | Protect the integrity of logs and backups | Object Lock COMPLIANCE, versioning, log-file validation, deny-delete | PoC case 1 | **Strong** for logs; workload backup (AWS Backup vault lock) not in scope yet |
| Art. 9(4)(e) / 13 (Change management, learning) | Documented, controlled ICT change | Infrastructure as code with PR review and CI gates; SCP limits out-of-band changes to firewall and routes | CI workflow; PoC 5/5 | Strong |
| Art. 28–30 (ICT third-party risk) | Manage risk from ICT providers (incl. the cloud provider) | Region restriction; customer-managed keys; exit-friendly IaC | region SCP; PoC case 4 | Partial: the contractual register of information is organisational |

## 3. CIS AWS Foundations Benchmark v3.0 (selected, by control title)

| CIS control (title) | Implemented by | Status |
|---|---|---|
| Ensure CloudTrail is enabled in all regions | Org trail `is_multi_region_trail = true` | ✅ |
| Ensure CloudTrail log file validation is enabled | `enable_log_file_validation = true` | ✅ |
| Ensure CloudTrail logs are encrypted at rest using KMS CMKs | `kms_key_id` = log-archive CMK | ✅ |
| Ensure rotation for customer-created symmetric CMKs is enabled | `enable_key_rotation = true` on all 6 keys | ✅ |
| Ensure S3 bucket access logging is enabled on the CloudTrail S3 bucket | `aws_s3_bucket_logging.logs` | ✅ |
| Ensure VPC flow logging is enabled in all VPCs | Inspection VPC + spoke flow logs | ✅ for managed VPCs |
| Ensure the default security group of every VPC restricts all traffic | `aws_default_security_group` with no rules | ✅ |
| Monitoring metric filters & alarms (unauthorised API calls, root usage, console without MFA, IAM/CloudTrail/SCP/gateway changes) | `org-trail` CIS filters (7) | ✅ 7 of 15. Missing: security group, NACL, route table, VPC, KMS disable, S3 policy and Config changes (backlog B1) |
| Ensure AWS Config is enabled in all regions | Assumed from Control Tower baseline | ⚠️ Not in this repo |
| Ensure IAM Access Analyzer is enabled | Organization analyzer | ✅ |
| Eliminate use of the root user | SCP `DenyRootUser` (member accounts) | ✅ members; management root needs hardware MFA (procedural) |

## 4. Static analysis summary

- **Checkov 3.4.14:** 0 failed checks. All 25 suppressions are justified in `docs/checkov-skip-register.md`. Most are KMS key-policy `Resource "*"` (standard). The rest are the access-log bucket, cross-region replication (L5), the break-glass users and CloudTrail SNS.
- **TFLint 0.66 + AWS ruleset 0.40:** 0 issues.
- **Independent review:** 9 findings. All are fixed and retested (see `EVIDENCE.md`).

## 5. Findings and recommendations (prioritised)

| ID | Severity | Finding | Recommendation |
|---|---|---|---|
| B1 | Medium | 8 CIS monitoring filters missing | Add the remaining metric filters to `org-trail` |
| B2 | Medium | Exfiltration possible to attacker-owned AWS resources through the allowed `.amazonaws.com` (threat T5) | VPC endpoints with `aws:ResourceOrgID` policies; drop `.amazonaws.com` from the allowlist |
| B3 | Medium | No alarm if log delivery stops | Metric on the trail's `CloudWatchLogs` delivery plus a GuardDuty Stealth finding route |
| B4 | Medium | No automated containment | EventBridge → Lambda to move a compromised account to the Suspended OU (with human approval step) |
| B5 | Medium | GitHub Actions not SHA-pinned (L8) | Pin and enable Dependabot |
| B6 | Low | Log archive single-region (L5) | Object-Lock-enabled replication to eu-central-2 |
| B7 | Low | Network Firewall lacks App-ID/TLS inspection | Evaluate the Advanced Inspection tier or a Palo Alto VM-Series behind a Gateway Load Balancer if L7 parity is required |
