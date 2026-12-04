# Northstar Digital Financial Services — Zero-Trust AWS Landing Zone

> **Portfolio project.** Northstar DFS is a **fictional** Frankfurt-based payments and digital-banking company. All account IDs, domains and email addresses are placeholders.

A multi-account AWS landing zone for a regulated financial-services customer in **eu-central-1**, written in Terraform/OpenTofu. It covers identity federation, preventive guardrails, immutable audit logging, organization-wide threat detection and centrally inspected hub-and-spoke networking. Every control is checked by automated tests and static analysis, and the results are saved as evidence.

![Landing zone overview](diagrams/01-landing-zone-overview.png)

## Customer scenario (summary)

Northstar is moving its payments platform from a colocation facility in Frankfurt to AWS. As a BaFin-supervised payment institution, it falls under **DORA** (Regulation (EU) 2022/2554, applicable since 17 January 2025). BaFin repealed the payment-sector IT circular (ZAIT) on 16 January 2025, and BAIT will be fully repealed at the end of 2026. Together with its EU data-residency commitments, this means the CISO needs:

1. **No standing access.** Workforce identities come from Entra ID. Engineers get short-lived, role-scoped sessions, and break-glass use is alerted.
2. **Evidence that cannot be tampered with.** Audit logs are write-once (WORM) and encrypted, and the security baseline cannot be switched off from inside workload accounts.
3. **Inspection of all traffic.** Internet egress is allowlisted by domain. Traffic between spokes is denied unless a rule allows it.
4. **EU-only data processing.** Regional services are restricted to Frankfurt and Zurich.

## What is built

| Domain | Implementation | Module |
|---|---|---|
| Organization & guardrails | OUs (Infrastructure, Workloads/Prod/NonProd, Sandbox, Suspended), 5 SCPs, optional Control Tower controls | `org-governance` |
| Identity | IAM Identity Center permission sets (1–8 h sessions), IdP-group assignments, 2 MFA-enforced break-glass users with alerting | `identity` |
| Immutable logging | KMS CMK (rotation), S3 Object Lock **COMPLIANCE** 365 d, TLS-only, deletion denied, tiering to Glacier IR / Deep Archive | `log-archive` |
| Audit trail | Organization multi-region CloudTrail, log-file validation, CloudWatch copy, 7 CIS metric filters + alarms | `org-trail` |
| Detection | GuardDuty (all protection plans, auto-enable ALL), Security Hub central config (FSBP + CIS 3.0), org Access Analyzer, High/Critical → EventBridge → KMS-encrypted SNS | `security-services` |
| Network | Transit Gateway (no default RT, no auto-accept, org-only RAM share), Inspection VPC, AWS Network Firewall (strict order, default drop, FQDN allowlist, east-west allow rules), flow logs | `network-inspection` |
| Workload spoke | Private-only VPC, 0/0 → TGW, data-tier NACL, flow logs to central archive, explicit TGW acceptance | `workload-vpc` |
| Secure CI/CD | GitHub Actions: fmt / validate / TFLint / mocked tests / Checkov on PR; OIDC-federated plan on main | `.github/workflows` |

## Verification status

The project uses four separate status levels: **GENERATED → EXECUTED → TESTED → INDEPENDENTLY VERIFIED**. See [`EVIDENCE.md`](EVIDENCE.md) for the evidence and the status of each component.

| Component | Status |
|---|---|
| Terraform modules + root composition | **TESTED.** Mocked providers only; nothing has been deployed to AWS. Independent verification of commit `796d552` returned VERIFIED WITH ISSUES. All 9 findings are fixed (`0e42f0d`, `144e662`). See EVIDENCE.md. |
| Static analysis (fmt, validate, TFLint + AWS ruleset, Checkov) | **TESTED.** 0 failed checks, 25 documented suppressions. |
| GitHub Actions workflow | **EXECUTED (lint only).** actionlint passes, but the workflow has not run on GitHub. |
| Live AWS deployment | **NOT DONE.** This needs a real AWS Organization, Control Tower and paid resources, plus the owner's approval. |

## Repository layout

```
terraform/
  envs/prod/            root composition, 5 provider aliases (mgmt, log-archive, security, network, payments-prod)
    tests/              tofu test suite (mocked providers)
  modules/<module>/     reusable modules (+ module-level tests for log-archive, org-governance)
  .tflint.hcl
diagrams/               diagrams-as-code (Python) + rendered PNGs
docs/                   architecture, known limitations, Checkov skip register
evidence/logs/<run>/    raw logs of every validation run
scripts/validate.sh     reproducible local pipeline
```

## Run the validation pipeline

Requirements: OpenTofu ≥ 1.8 (or Terraform ≥ 1.7), TFLint ≥ 0.50 with `tflint-ruleset-aws`, Checkov 3.x and actionlint.

```bash
./scripts/validate.sh          # runs 10 gates, writes evidence/logs/<UTC-timestamp>/
```

## Deploying for real (not yet done)

1. Set up a Control Tower landing zone in eu-central-1. Control Tower creates the Security OU, Log Archive and Audit accounts.
2. Vend the Network and payments-prod accounts through Account Factory.
3. Create the `northstar-security-pipeline` role in each account, trusted by GitHub OIDC (`token.actions.githubusercontent.com`) and scoped to this repository and the `main` branch.
4. Copy `backend.hcl.example` to `backend.hcl` and `terraform.tfvars.example` to `terraform.tfvars`, then run `tofu init -backend-config=backend.hcl && tofu plan`.
5. Before you apply, read [`docs/known-limitations.md`](docs/known-limitations.md). Object Lock COMPLIANCE mode is **irreversible** for the retention period.

## Portfolio pack

| Deliverable | File |
|---|---|
| Customer scenario & discovery | [`docs/customer-scenario.md`](docs/customer-scenario.md) |
| Architecture & ADRs | [`docs/architecture.md`](docs/architecture.md) |
| Threat model (STRIDE per trust boundary) | [`docs/threat-model.md`](docs/threat-model.md) |
| Security assessment (DORA + CIS mapping) | [`docs/security-assessment.md`](docs/security-assessment.md) |
| Cost analysis (≈ $1.1k/month baseline) | [`docs/cost-analysis.md`](docs/cost-analysis.md) · model: `cost/cost_model.py` |
| Proof of concept: 5 injected misconfigurations, 5 blocked | [`poc/guardrail-poc.sh`](poc/guardrail-poc.sh) · `evidence/poc/20261204T064324Z/RESULTS.md` |
| Technical walkthrough | [`docs/technical-walkthrough.md`](docs/technical-walkthrough.md) |
| 10-minute demo script | [`docs/demo-script.md`](docs/demo-script.md) |
| Executive presentation (7 slides) | [`presentation/northstar-executive-briefing.pptx`](presentation/northstar-executive-briefing.pptx) |
| Screenshots (local evidence, not the AWS console) | [`screenshots/`](screenshots/) |
| Test reports & evidence | [`EVIDENCE.md`](EVIDENCE.md), `evidence/logs/` |
| Known limitations | [`docs/known-limitations.md`](docs/known-limitations.md) |

## About

Built by Sampada Rijal, a BSc (Hons) Computer Science (Cyber Security) student, as a portfolio project on cloud security and zero-trust architecture for regulated financial services. The implementation was AI-assisted (Claude); the design decisions are documented in `docs/architecture.md`.
