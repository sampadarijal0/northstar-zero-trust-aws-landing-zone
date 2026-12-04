# Evidence Report — Phase 1 (Landing Zone IaC)

**Final run ID:** `20261204T065256Z` · **Commit:** `8861d9c` · **Raw logs:** [`evidence/logs/20261204T065256Z/`](evidence/logs/20261204T065256Z/). Earlier runs (kept in the private archive, not in this public copy): `20261204T060911Z` (`796d552`, pre-review) and `20261204T061730Z` (`0e42f0d`, after fixes V1–V8)
**Toolchain:** OpenTofu 1.10.7 · hashicorp/aws 6.25.0 (OpenTofu mirror) · TFLint 0.66.0 + ruleset-aws 0.40.0 · Checkov 3.4.14 · actionlint 1.7.7

## Status definitions
- **GENERATED.** The file was created but not executed.
- **EXECUTED.** The command or action actually ran.
- **TESTED.** The item passed the stated tests, with logs saved.
- **INDEPENDENTLY VERIFIED.** The evidence was re-run or reviewed by a process separate from the one that generated it. See the last section.

## Gate results (final run)

| # | Gate | Exit | Result |
|---|---|---|---|
| 01 | `tofu fmt -check -recursive` | 0 | No diffs |
| 02 | `tofu init -backend=false` | 0 | aws 6.25.0 installed from local mirror |
| 03 | `tofu validate` | 0 | Configuration valid |
| 04 | TFLint root (all terraform rules + AWS ruleset, local modules) | 0 | 0 issues |
| 05 | TFLint each module | 0 | 0 issues across 7 modules |
| 06 | `tofu test` root suite | 0 | **7/7 pass**: 5 control suites (28 assertions) + 2 negative tests |
| 07 | `tofu test` log-archive | 0 | **5/5 pass** (3 negative validation tests) |
| 08 | `tofu test` org-governance | 0 | **3/3 pass** |
| 09 | Checkov (terraform) | 0 | **313 passed, 0 failed, 25 skipped** (283 before the V9 fix added resources). Every skip is justified in [`docs/checkov-skip-register.md`](docs/checkov-skip-register.md) |
| 10 | actionlint (workflow) | 0 | No findings |

## Controls proved by tests (mocked providers)

| Control | Test |
|---|---|
| Five SCPs, each under the 5,120-char quota | `scp_guardrails` |
| Region restriction = eu-central-1, eu-central-2 only | `scp_guardrails` |
| `cloudtrail:StopLogging` denied org-wide | `scp_guardrails` |
| IMDSv2 required in workloads | `scp_guardrails` |
| Suspended OU denies `*` | `suspended_ou_denies_everything` (org-governance module suite) |
| Non-EU region in allowed list → rejected | `rejects_non_eu_region` (org-governance module suite) |
| Firewall `Update*` restricted to the pipeline; GuardDuty not exempt from the region SCP | `scp_guardrails` |
| CIS alarms wired to an SNS topic | `detection_services` |
| Object Lock COMPLIANCE ≥ 365 d, versioning, all 4 public-access blocks, KMS rotation | `immutable_logging` |
| Retention < 365 d / invalid lock mode / bad org ID → rejected | log-archive negative tests |
| GuardDuty auto-enable ALL, Security Hub CENTRAL, CIS 3.0 enforced | `detection_services` |
| Org trail multi-region + org-wide + log file validation | `detection_services` |
| 2 break-glass users; all sessions ≤ 8 h; PlatformEngineer ≤ 2 h | `identity_controls` |
| TGW: no default RT association/propagation, no auto-accept; org-only RAM share | `network_inspection` |
| Appliance mode on, firewall delete protection on, default drop | `network_inspection` |
| Spoke default route → TGW (no local internet) | `network_inspection` |
| Non-Frankfurt home region / malformed account ID → rejected | negative tests |

## Defects found and fixed (diagnose → fix → retest)

Earlier failing runs were done interactively in this build session. Their logs were not kept (the log directory was cleared before the final committed run), so this table is the record of them.

| # | Found by | Defect | Fix |
|---|---|---|---|
| 1 | Design review | Break-glass EventBridge rule targeted an SNS topic in another account, with no cross-account policy | The identity module now creates its own KMS-encrypted SNS topic in the management account |
| 2 | Design review | `not_resources = []` alongside `resources` in the MFA policy | Removed |
| 3 | Design review | Cross-account VPC flow logs to the archive bucket had no bucket or KMS permissions | Added `delivery.logs.amazonaws.com` statements scoped by `aws:SourceOrgID` |
| 4 | `tofu fmt` | Alignment in 2 files | Auto-formatted |
| 5 | `tofu test` | OpenTofu does not support `mock_provider { source = ... }` | Mock data inlined per alias |
| 6 | `tofu test` | Random mock IDs failed AWS provider validation (OU parent ID, UUIDs, ARNs) | Realistic mock identifiers added |
| 7 | `tofu test` | List-vs-tuple equality made a correct assertion fail | Compared as sets |
| 8 | `tofu test` | `expect_failures` cannot reference child-module variables | Negative tests moved to module-level suites |
| 9 | `tofu test` | `bucket_name` output used the computed `id` | Changed to the configured `bucket` attribute |
| 10 | TFLint | Unused `aws_region` data source and `local.account_id` in workload-vpc | Removed |
| 11 | Checkov CKV_AWS_331 | TGW auto-accepted shared attachments | Auto-accept disabled, explicit accepter added, test assertion added |
| 12 | Self-review | The workflow first used commit SHAs for actions that could not be verified | Replaced with tag references and flagged as limitation L8 |

## Independent verification

**Method:** a separate agent with no part in writing the code cloned the repository into a clean directory, re-ran `scripts/validate.sh` (run `20261204T061127Z` on commit `796d552`), compared every published number with its own results and audited the Terraform by hand.

**Result: VERIFIED WITH ISSUES.** All 10 gates and every published number reproduced (7/7, 24 assertions, 5/5, 3/3, Checkov 283/0/25). No fabricated or overstated claims were found. The audit raised these issues, which mocks cannot detect:

| ID | Severity | Finding | Resolution (commit `0e42f0d`) |
|---|---|---|---|
| V1 | Would fail on apply | The bucket policy denied `PutBucketObjectLockConfiguration` to everyone, with no ordering, so later retention changes were blocked permanently | Removed from the bucket policy. The policy now `depends_on` the Object Lock config. The SCP protects the action instead, with a pipeline exemption |
| V2 | Would fail on apply | The org trail could be created before the bucket policy existed (InsufficientS3BucketPolicy) | `bucket_name` / `bucket_arn` outputs now `depends_on` the bucket policy |
| V3 | Would fail on apply | RAM sharing with the organization was never enabled, and spokes could attach before the share existed | Added `aws_ram_sharing_with_organization`. The TGW ID output now depends on the RAM associations |
| V4 | Plausible apply conflict | Delegating the admin account auto-enables Security Hub/GuardDuty, which then conflicts with the explicit create | Services are enabled in the admin account first, and the delegation `depends_on` them |
| V5 | Design | The 7 CIS alarms notified nobody | Wired to the management-account alert topic. KMS and topic policies allow `cloudwatch.amazonaws.com`. A test was added |
| V6 | Design | The SCP blocked log-group and lifecycle changes for *every* resource, but did not block firewall-policy or TGW-route changes | Log and S3 protections are now scoped to `/${prefix}/*` and the archive buckets. Network Firewall `Update*/Delete*/Associate*` and TGW route changes are denied to everyone except the pipeline. A test was added |
| V7 | Design | The security account had KMS decrypt but no `s3:GetObject`, and decrypt was limited to CloudTrail objects | Added a `SecurityTeamRead` bucket statement. Decrypt is now scoped by `kms:ViaService = s3` |
| V8 | Design | The region SCP exempted `guardduty:*` and `securityhub:*` | Exemptions removed (service-linked roles are unaffected by SCPs). A test was added |
| V9 | Design | Break-glass alerting misses us-east-1 IAM events | Fixed in `144e662`: us-east-1 rule forwards to the home-region bus, with an IAM role scoped to `events:PutEvents`. A test was added |
| N1–N3 | Nit | Runtime Monitoring not auto-enabled org-wide; KMS service principals had no conditions; PlatformEngineer could disable keys or change key policies | All fixed |

**Status after fixes:** the post-fix code is **TESTED** (final run above). Fixes V1–V4 concern AWS API ordering, which mocks cannot show, so they stay unproven until a real apply (L11). A second independent verification of the final commit is recorded below.

## Second independent verification (final commit `60e7b43`)

A separate agent cloned the repository and re-ran every gate, the PoC, the automation tests, the classifier, one n8n workflow and the cost model.

**Result: VERIFIED WITH ISSUES (low severity only).**
- All numbers reproduced: 10/10 gates, 7/7 + 5/5 + 3/3 tests, Checkov 313/0/25, PoC 5/5, pytest 18/18, classification 1/10/3, cost totals 1114.0 / 1406.0 / 3521.8.
- The V9 fix was judged correct, with no new apply-time risk.
- Spot-checks against live job postings, certification fee sources and DORA/ZAIT dates passed. No invented personal facts were found.
- Low issues raised (a missing section, a stale status row, one non-verbatim quote, a "~20 years" figure that depends on its basis) were fixed in the next commit.

## Guardrail proof of concept

`poc/guardrail-poc.sh` injects 5 misconfigurations into a throw-away copy of the code. **All 5 were blocked**, each by the intended control test. See `evidence/poc/20261204T064324Z/RESULTS.md` and the per-case logs.

## Not verified (by design or blocked)

- **Live AWS behaviour.** No deployment and no `plan` against real accounts. This needs the owner's approval and a real org (see `docs/known-limitations.md`, L1).
- **GitHub Actions execution.** The workflow has only been linted. No repository has been published, which also needs the owner's approval.
- **Control Tower control identifiers** (L3).
