# Demo Script: 10-Minute Customer Demo (recordable)

**Audience:** Northstar CISO and Head of Platform (fictional).
**Format:** screen share, terminal on the left and diagram on the right.
**Recording:** OBS Studio or Loom at 1080p. Run `./scripts/validate.sh` and `./poc/guardrail-poc.sh` once beforehand to warm caches.

> Recording status: **not recorded.** The cloud sandbox has no screen or microphone. Everything you need to record it is below.

## Setup checklist

- [ ] `git clone` the repo, then `tofu version`, `tflint --version`, `checkov --version`
- [ ] Open `diagrams/01-landing-zone-overview.png` and `02-traffic-flow.png`
- [ ] Terminal font ≥ 18 pt, notifications off
- [ ] Tabs open: `EVIDENCE.md`, `docs/cost-analysis.md`

## Script

| Time | Show | Say (key lines) |
|---|---|---|
| 0:00–0:45 | Title slide or README | "Katrin, last time you said the lost tender came down to evidence: proving controls, not just having them. In ten minutes I'll show you a landing zone where your three biggest fears are prevented before a change ever reaches AWS." |
| 0:45–2:00 | Diagram 01 | Walk the left-to-right flow: identity in from Entra, the organization and guardrails, logs into the vault, detection in the security account, all traffic through the inspection hub. "Every box is code you can review." |
| 2:00–3:30 | `org-governance/main.tf`: the region and protect-baseline SCPs | "Even a full administrator in a payments account cannot stop CloudTrail, switch off GuardDuty, open the firewall, or run anything outside Frankfurt or Zurich. That's not policy on paper; it's an AWS-enforced ceiling." |
| 3:30–5:00 | `log-archive/main.tf`: Object Lock COMPLIANCE | "This is your DORA Article 12 answer. For 365 days, nobody, including our own root user, can delete or alter these logs. Your auditor gets evidence that can't be tampered with." |
| 5:00–7:30 | **Live:** `./poc/guardrail-poc.sh` | "Now let's try to break it. I'm simulating five real mistakes: shortening log retention, auto-accepting network attachments, opening the log bucket, adding a US region, and switching the firewall to allow everything." Wait for `blocked=5/5`. "Each one was stopped in the pipeline, in seconds, before touching AWS." |
| 7:30–8:30 | Diagram 02 | "Every packet from payments goes through the firewall. Outbound, only the domains you approved; inside, only the flows you listed. Everything else is dropped and logged." |
| 8:30–9:30 | `docs/cost-analysis.md` | "The baseline is about $1.1k a month, and more than half of that is the firewall endpoints. Your last finding cost around €250k, so this layer pays for itself many times over." |
| 9:30–10:00 | `EVIDENCE.md` (status table) | "Here's what's proven and what isn't yet: it's tested in code but not yet deployed. Proposed next step: a two-week proof of value in a sandbox account to show the same controls live." **Ask:** "Who on your side would own that sandbox?" |

## Likely questions (have these answers ready)

- **"Can you show it in real AWS?"** "Not today; that's exactly what the proof of value is for. The code is ready, and the deployment steps are in the README."
- **"Why not our Palo Alto?"** The inspection VPC is appliance-agnostic: a VM-Series behind a Gateway Load Balancer can drop in. Mention the cost trade-off.
- **"What about Azure?"** The same pattern works with Azure Policy, Azure Firewall and immutable blob storage. Offer it as a follow-up.
