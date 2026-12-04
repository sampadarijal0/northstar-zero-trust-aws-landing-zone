# Architecture & Design Decisions

## Account model (AWS Security Reference Architecture-aligned)

| OU | Account | Purpose |
|---|---|---|
| Root | Management | Organizations, Control Tower, IAM Identity Center, org CloudTrail, break-glass. **No workloads.** |
| Security (CT-managed) | Log Archive | Immutable org logs (S3 Object Lock + KMS) |
| Security (CT-managed) | Security Tooling / Audit | Delegated admin for GuardDuty, Security Hub, Access Analyzer; alert routing |
| Infrastructure | Network | Transit Gateway, Inspection VPC, Network Firewall, centralized egress |
| Workloads/Prod | payments-prod | Example spoke: private-only VPC |
| Workloads/NonProd, Sandbox | — | Same baseline, looser IAM |
| Suspended | — | Deny-all quarantine |

## Key decisions (ADR-style)

**ADR-01: Control Tower + Terraform rather than Terraform only.** Control Tower owns the account lifecycle and the mandatory guardrails. Terraform owns Northstar-specific customizations: SCPs, the network and the detection configuration. *Trade-off:* drift between the two is possible, so Control Tower-owned resources are never redefined in Terraform.

**ADR-02: Delegated administration.** GuardDuty, Security Hub and Access Analyzer are administered from Security Tooling rather than Management, so the most privileged account stays as small as possible.

**ADR-03: Security Hub central configuration.** A single configuration policy at the org root enforces FSBP + CIS 3.0 everywhere, so a workload team cannot disable a standard. Disabled controls must be listed explicitly in `disabled_control_ids`, each with a risk acceptance.

**ADR-04: Object Lock in COMPLIANCE mode, not GOVERNANCE.** Even the root user cannot shorten retention, which is the evidence regulators expect. *Risk:* misconfigured retention cannot be undone. The variable is validated (≥ 365 d) and a deny-delete bucket policy is added on top.

**ADR-05: Centralized inspection with appliance mode.** One firewall fleet costs less than per-VPC firewalls and gives a single place to enforce policy. Appliance mode keeps flows on the same AZ endpoint, which prevents asymmetric drops. The spoke TGW route table only has 0/0 → inspection, so spokes cannot talk to each other without passing through the firewall.

**ADR-06: Strict rule order + `drop_established`.** This is default deny. The east-west allow rules (priority 100) are evaluated before the egress FQDN allowlist (priority 200). `HOME_NET` is overridden to the spoke supernet; without the override, the domain rules would never match spoke traffic. This is a common misconfiguration.

**ADR-07: Break-glass IAM users rather than an emergency Identity Center role.** Break-glass access has to work when the IdP or Identity Center is unavailable. Two named users with hardware MFA have their credentials held under dual control. A policy denies every action when MFA is absent and blocks access-key creation, and EventBridge alerts on every use.

**ADR-08: No IAM users or access keys in workloads (SCP).** Combined with GitHub OIDC for CI/CD, this removes long-lived credentials outside the break-glass exception.

**ADR-09: Explicit TGW attachment acceptance.** Auto-accept is disabled, even though the RAM share is limited to the organization. The network team accepts each attachment in code (`aws_ec2_transit_gateway_vpc_attachment_accepter`). This was found by Checkov CKV_AWS_331 and fixed.

## Zero-trust mapping (NIST SP 800-207 tenets → controls)

| Tenet | Control here |
|---|---|
| Every access is authenticated and authorized per session | Identity Center with IdP MFA, 1–8 h sessions, no standing keys |
| Least privilege | Job-function permission sets, deny-tampering inline policy, SCPs |
| Never trust the network | Private-only spokes, deny-by-default east-west, FQDN egress allowlist |
| Continuous monitoring | Org CloudTrail, GuardDuty (all plans), Security Hub, CIS alarms, flow logs |
| Assume breach | WORM logs, tamper-protection SCP, quarantine OU, break-glass alerting |
