# Technical Walkthrough

A guided read of the code, in the order you would explain it to a customer's platform team. Each stop says **what** the code does, **why** it matters, and the **interview-grade detail** worth knowing.

## Stop 1: Organization and guardrails (`modules/org-governance`)

- **What:** Five OUs alongside the Security OU that Control Tower manages, and five SCPs attached to the root, the Workloads OU and the Suspended OU.
- **Why:** SCPs are the only control that a member-account administrator cannot override. They set the maximum permissions in each account; they never grant anything.
- **Detail:**
  - The region SCP uses `NotAction` with a list of global services, because IAM, STS, Route 53 and similar services are anchored in us-east-1.
  - GuardDuty and Security Hub are *not* exempt. Their service-linked roles are unaffected by SCPs, so multi-region detection keeps working.
  - SCPs have a 5,120-character limit, which is tested in `scp_guardrails`.
  - Exemptions use `aws:PrincipalArn` with `ArnNotLike`, scoped to the Control Tower execution role and the pipeline role only.

## Stop 2: Immutable evidence (`modules/log-archive`, `modules/org-trail`)

- **What:** An organization CloudTrail writes into an S3 bucket in a separate Log Archive account. The bucket uses Object Lock in **COMPLIANCE** mode for 365 days, SSE-KMS with bucket keys, and TLS 1.2 or later only.
- **Why:** DORA Art. 12 and audit integrity: an attacker who gains admin access must not be able to erase their tracks.
- **Detail:**
  - COMPLIANCE mode cannot be shortened, even by the root user. GOVERNANCE mode can be bypassed with `s3:BypassGovernanceRetention`.
  - The KMS key policy uses `aws:SourceArn` plus the `kms:EncryptionContext:aws:cloudtrail:arn` condition to prevent the confused-deputy problem.
  - The bucket-name output `depends_on` the bucket policy, so the trail is never created before CloudTrail is allowed to write. This was found by independent verification (V2).

## Stop 3: Detection at organization scale (`modules/security-services`)

- **What:** GuardDuty and Security Hub are administered by delegation from the Security Tooling account. Security Hub **central configuration** applies FSBP + CIS 3.0 at the org root. An organization-wide Access Analyzer runs too. High and Critical findings go to EventBridge, then to a KMS-encrypted SNS topic.
- **Why:** Every new account is covered automatically, with no manual onboarding.
- **Detail:**
  - The services are enabled in the admin account *before* delegation, to avoid a conflict (V4).
  - The SNS topic's KMS key policy must allow `events.amazonaws.com`, or EventBridge deliveries fail silently.

## Stop 4: Identity (`modules/identity`)

- **What:** Entra ID provides SAML and SCIM into Identity Center. There are four permission sets with sessions of 1–8 hours, and group assignments are defined in code. Two break-glass IAM users are MFA-enforced and have no access keys.
- **Why:** There are no long-lived credentials. Access follows the IdP joiner/mover/leaver lifecycle.
- **Detail:**
  - Break-glass users are IAM users, not Identity Center users, because break-glass must still work when the IdP is down.
  - IAM API events land in us-east-1, so a forwarder rule sends them to the home-region bus (V9).

## Stop 5: Network inspection (`modules/network-inspection`, `modules/workload-vpc`)

- **What:** A Transit Gateway with two route tables: `spokes` sends 0/0 to inspection, and `inspection` holds the propagated spoke routes. An Inspection VPC has TGW, firewall and public subnets per AZ. Network Firewall uses strict rule order with `drop_established`.
- **Why:** All north-south and east-west traffic passes through one policy enforcement point.
- **Detail:**
  - **Appliance mode** on the inspection attachment keeps both directions of a flow on the same AZ firewall endpoint.
  - The firewall rule groups override `HOME_NET` to the spoke supernet. The default is the inspection VPC CIDR, which would make the domain rules never match spoke traffic.
  - Auto-accept is disabled; each spoke attachment is explicitly accepted in the network account.
  - Chaining NAT behind Network Firewall waives the NAT hourly and processing charges.

## Stop 6: Pipeline and proof (`.github/workflows`, `scripts/validate.sh`, `poc/guardrail-poc.sh`)

- **What:** Ten local gates and a CI workflow. Pull requests get no AWS credentials; `main` gets short-lived OIDC credentials for `plan`.
- **Proof:** the PoC injects 5 realistic misconfigurations, and all 5 are blocked before reaching AWS.
- **Honest limit:** the tests use mocked providers. They prove that the code encodes the intent, not how AWS behaves at runtime. Phase 3 (live sandbox) closes that gap.
