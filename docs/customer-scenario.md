# Customer Scenario: Northstar Digital Financial Services (fictional)

> Northstar DFS is a **fictional** company created for this portfolio. Any resemblance to a real firm is unintended.

## Company profile

| | |
|---|---|
| HQ | Frankfurt am Main |
| Business | B2B payments processing and embedded-finance APIs for German Mittelstand e-commerce merchants |
| Size | ~420 employees, ~110 engineers, €38M revenue |
| Regulatory status | Payment institution under BaFin supervision (ZAG); in scope of **DORA** as a financial entity; GDPR |
| Current estate | Two colocation racks in Frankfurt; VMware; Palo Alto HA pair; on-prem AD synced to Microsoft Entra ID; Jenkins |
| Trigger event | The colocation contract ends in 14 months. The board approved "cloud-first on AWS" after a lost tender, in which an enterprise customer asked for evidence of a modern zero-trust control set |

## Stakeholders (discovery map)

| Person (fictional) | Role | What they care about | What they fear |
|---|---|---|---|
| Dr. Katrin Vogel | CISO | Provable controls for BaFin and DORA audits; no loss of visibility during migration | Shadow IT accounts, log gaps, "who changed the firewall?" |
| Jonas Reiter | Head of Platform Engineering | Engineer speed; infrastructure as code; no ticket queue for every port | A security model that blocks deployments |
| Miriam Okafor | CFO | Predictable run cost; exit from capex; no surprise data-transfer bills | Cloud cost overrun; the cost of a regulatory finding |
| Lukas Brandt | Network Lead | Keeping inspection parity with the Palo Alto pair | Losing L7 egress control; asymmetric routing |
| External auditor | DORA / ISAE 3402 | Immutable evidence and a documented ICT risk framework | Evidence that can be altered |

## Discovery questions used (and the answers that shaped the design)

1. *"If an attacker had admin in one workload account tomorrow, what must they never be able to do?"* → Turn off logging or detection, or delete evidence. This led to the `protect-security-baseline` SCP and Object Lock in COMPLIANCE mode.
2. *"Where must customer data physically live?"* → In the EU only, with Germany preferred and a Swiss DR option. This led to the `region-restriction` SCP (eu-central-1 and eu-central-2).
3. *"How do engineers get production access today, and how long does it last?"* → Through shared AD admin accounts that never expire. This led to Identity Center permission sets of 1–8 h and no IAM users.
4. *"What happens to access if Entra ID is down?"* → Nobody had thought about it. This led to the two monitored break-glass users.
5. *"Which outbound destinations does the payments platform actually need?"* → A short list: AWS APIs, the payment partner, SWIFT and reference-rate feeds. This led to the FQDN allowlist with default drop.
6. *"Do services talk to each other across environments?"* → Rarely, and the cases are documented. This led to explicit east-west allow rules and denying the rest.
7. *"What does a security finding cost you today?"* → One audit finding cost about €250k in remediation consulting and delayed a product launch. This became the basis for the commercial justification.

## Success criteria agreed with the customer

| # | Criterion | How it is shown |
|---|---|---|
| S1 | No standing human admin access in workload accounts | SCP `workload-baseline`; Identity Center sessions ≤ 8 h; tests `identity_controls` |
| S2 | Logs cannot be altered or deleted for ≥ 1 year | Object Lock COMPLIANCE 365 d; test `immutable_logging`; PoC case 1 |
| S3 | Detection is on everywhere, automatically, for every new account | GuardDuty auto-enable ALL; Security Hub central configuration |
| S4 | All egress and east-west traffic is inspected, deny by default | TGW route tables + Network Firewall strict order; PoC cases 2 and 5 |
| S5 | Data stays in the EU | Region SCP; PoC case 4 |
| S6 | Baseline run cost < €1,500/month before workloads | `docs/cost-analysis.md` (≈ $1.1k, about €1.0k) |
| S7 | Guardrails are enforced in CI before any change reaches AWS | `.github/workflows/landing-zone-ci.yml`; PoC 5/5 blocked |

## Objections heard and how they were handled

| Objection | Response |
|---|---|
| "Network Firewall is weaker than our Palo Alto NGFW." | That is partly fair: Network Firewall is Suricata-based, without App-ID. The design keeps the inspection VPC appliance-agnostic, so a Palo Alto VM-Series behind a Gateway Load Balancer can replace it if L7 parity is a hard requirement. The trade-off is about 4× cost and the operational overhead of licensing. |
| "SCPs will slow my engineers down." | SCPs only deny actions that tamper with security or residency. Everything else is fast, self-service infrastructure as code. Exceptions go through the pipeline role, not tickets. |
| "Why not just use Control Tower defaults?" | Control Tower is the foundation (account vending, mandatory controls). The Northstar-specific controls (residency, firewall, BaFin-grade retention) sit on top as code, so they can be reviewed and audited. |
| "It costs more than our colo firewall." | Compare total cost: hardware refresh, 24×7 operations and audit evidence effort on one side, about €1k/month managed and autoscaled on the other. And a single avoided finding (≈ €250k) covers about 19 years of the entire baseline run cost. |
