# Northstar Project Brief

**Project:** Zero-Trust AWS Landing Zone for "Northstar Digital Financial Services", a fictional Frankfurt payments company
**Author:** Sampada Rijal, BSc (Hons) Computer Science (Cyber Security), Asia Pacific University
**Repository:** https://github.com/sampadarijal0/northstar-zero-trust-aws-landing-zone
**Status:** Designed, built in Terraform and tested with automated checks. **Not deployed to a live AWS account.** AI-assisted implementation.

## 1. The problem

A BaFin-supervised payments company must move from a Frankfurt data centre to AWS under **DORA**, the EU's digital-resilience regulation for financial firms, in force since January 2025. Its CISO needs to **prove** to auditors that:

1. No one has standing admin access.
2. Audit logs cannot be altered or deleted.
3. All network traffic is inspected and blocked unless allowed.
4. Customer data stays in the EU.

## 2. The solution

| Area | What was built |
|---|---|
| Accounts & guardrails | AWS Organizations structure with 5 service control policies (EU-only regions, no turning off security tools, no long-lived credentials, IMDSv2) |
| Identity | Microsoft Entra ID sign-in through IAM Identity Center; sessions of 1–8 hours; 2 MFA-protected break-glass accounts with alerts |
| Evidence | Organization-wide CloudTrail into an S3 bucket with Object Lock in COMPLIANCE mode for 365 days (write-once, cannot be deleted), plus KMS encryption |
| Detection | GuardDuty and Security Hub (AWS best practices + CIS 3.0) on in every account; high and critical alerts sent automatically |
| Network | Transit Gateway hub with AWS Network Firewall: default deny, an allowlist of approved domains, and inspection of traffic between networks |
| CI/CD | GitHub Actions pipeline using short-lived credentials (no stored keys) |

## 3. Proof

- **15 automated security tests** pass, and the Checkov security scan reports **0 failed checks**.
- **5 deliberate misconfigurations injected, 5 blocked** before reaching AWS.
- An **independent review** found 9 issues, and all 9 were fixed.

## 4. Business case

- Estimated run cost is about **$1,100/month**, of which the firewall is roughly half.
- One avoided audit finding (≈ €250k) would cover about 19 years of running costs.
- Next step offered to the customer: a 2-week proof of value in a sandbox account.

## 5. Documents in the repository

Architecture & decisions · threat model (STRIDE) · DORA/CIS security assessment · cost analysis · customer scenario · technical walkthrough · 10-minute demo script · executive presentation · test evidence · known limitations.

## 6. Honest limitations

- Tests use simulated AWS, not a live account.
- The CI pipeline has not yet run on GitHub.
- Two open risks are documented: data could be exfiltrated through approved AWS domains, and the CI pipeline references actions by tag rather than a fixed version (unpinned).
