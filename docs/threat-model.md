# Threat Model: STRIDE per Trust Boundary

**Method:** STRIDE is applied to each trust boundary in the architecture (see `diagrams/01-landing-zone-overview.png`). Each threat lists the control that mitigates it, with its code location, and the risk that remains. Likelihood (L) and Impact (I) are rated 1–3. "Residual" is the rating after controls.

## Trust boundaries

| ID | Boundary | Crossing |
|---|---|---|
| TB1 | Entra ID → IAM Identity Center | SAML assertion + SCIM provisioning |
| TB2 | GitHub Actions → AWS | OIDC token → `northstar-security-pipeline` role |
| TB3 | Workload VPC → Internet | Egress through TGW → Network Firewall → NAT |
| TB4 | Spoke ↔ Spoke | East-west through TGW → Network Firewall |
| TB5 | All accounts → Log Archive | CloudTrail / flow-log delivery to S3 + KMS |
| TB6 | Human → Management account (break-glass) | IAM user + MFA |
| TB7 | Member account principals → Organization controls | SCP evaluation |

## Threats

| ID | TB | STRIDE | Threat | Control (code reference) | L×I before | Residual |
|---|---|---|---|---|---|---|
| T1 | TB1 | Spoofing | Phished engineer credentials used to sign in | IdP MFA and conditional access (customer Entra config); short sessions `PT1H`–`PT8H` (`envs/prod/main.tf` permission_sets) | 3×3 | **Medium**: depends on Entra conditional access, which is outside this repo |
| T2 | TB1 | Elevation | A user added to a privileged IdP group gains access to production | Group-to-permission-set assignments in code (`account_assignments`), reviewed via PR; PlatformEngineer has an inline deny on security services | 2×3 | Medium: IdP group membership governance is customer-owned |
| T3 | TB2 | Spoofing | A fork or PR from an attacker obtains AWS credentials | PR jobs have **no** `id-token: write`; only `push` to `main` gets OIDC; the role trust should pin `repo:` and `ref:refs/heads/main` (deployment step 3) | 2×3 | Low–Medium: trust-policy pinning is documented but not yet written as code |
| T4 | TB2 | Tampering | A compromised GitHub Action exfiltrates the token | Least-privilege workflow permissions; `persist-credentials: false`; **actions pinned by tag, not SHA (L8)** | 2×3 | **Medium**: fix L8 |
| T5 | TB3 | Info disclosure | Malware exfiltrates data to an attacker domain | FQDN allowlist (TLS SNI / HTTP Host), `drop_established` default (`network-inspection/main.tf`); PoC case 5 | 3×3 | Medium: allowed domains (e.g. `.amazonaws.com`) can be abused for exfiltration to an attacker's S3 bucket. Add VPC endpoints with endpoint policies restricted to org-owned resources |
| T6 | TB3 | Tampering | Workload creates its own IGW to bypass inspection | SCP `DenyIgwOutsideNetworkAccount` (`org-governance/main.tf`) | 2×3 | Low |
| T7 | TB4 | Elevation | Lateral movement from a compromised non-critical spoke to payments | Spoke TGW route table sends only 0/0 to inspection; explicit east-west allow list; NACL on the data tier | 2×3 | Low |
| T8 | TB4 | Tampering | Unauthorised VPC attaches to the TGW | RAM share limited to the org; auto-accept **disabled**; explicit accepter (`workload-vpc/main.tf`); PoC case 2 | 2×2 | Low |
| T9 | TB5 | Repudiation | An attacker deletes or alters CloudTrail logs to hide activity | Object Lock COMPLIANCE 365 d; bucket deny-delete; log-file validation; SCP denies `StopLogging/DeleteTrail`; PoC case 1 | 3×3 | **Low** |
| T10 | TB5 | Info disclosure | Logs readable by unintended principals | SSE-KMS CMK; TLS-only; public access block; reader access only for the security account via `kms:ViaService` | 2×2 | Low |
| T11 | TB5 | DoS | Log bucket policy or KMS key changes break delivery (silent log loss) | SCP `ProtectLogArchiveBuckets`; CIS alarm `cloudtrail-changes`; KMS deny on `ScheduleKeyDeletion/DisableKey` for PlatformEngineer | 2×3 | Medium: there is no "log delivery stopped" heartbeat alarm yet (backlog B3) |
| T12 | TB6 | Elevation | Break-glass credentials are stolen and used quietly | Hardware MFA; deny-without-MFA policy; no access keys; EventBridge alerts in **eu-central-1 and us-east-1** (V9 fix) | 1×3 | Low |
| T13 | TB7 | Elevation | A member-account admin disables GuardDuty or Security Hub | SCP `ProtectSecurityServices`; delegated admin in the security account | 2×3 | Low |
| T14 | TB7 | Tampering | Network admin opens the firewall or reroutes around it | SCP denies `network-firewall:Update*/Delete*/Associate*` and TGW route changes to everyone except the pipeline | 2×3 | Low (all changes go through PR review) |
| T15 | TB7 | Info disclosure | Data processed outside the EU | Region SCP (only eu-central-1/2), with a tight global-service exemption list | 2×3 | Low: global services (IAM, STS, Route 53) remain exempt by necessity |
| T16 | all | Tampering | Insecure infrastructure-as-code change merged | CI gates: fmt/validate/TFLint/tests/Checkov; PoC 5/5 blocked | 3×2 | Low |

## Top residual risks (owner → action)

1. **T5, exfiltration via allowed AWS domains.** Owner: Network. Add S3 and STS interface or gateway endpoints with `aws:ResourceOrgID` endpoint policies.
2. **T4, action supply chain.** Owner: Platform. Pin actions to verified SHAs and add Dependabot for actions.
3. **T11, silent log delivery failure.** Owner: SecOps. Add an alarm on missing log delivery and a GuardDuty `Stealth:` findings route.
4. **T1/T2, IdP is the primary trust anchor.** Owner: Identity. Require phishing-resistant MFA (FIDO2) for AWS-assigned groups and run quarterly access reviews.
