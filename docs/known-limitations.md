# Known Limitations & Honest Caveats

| # | Limitation | Impact | Plan |
|---|---|---|---|
| L1 | **Nothing has been deployed to AWS.** All tests use OpenTofu `mock_provider`. They prove that the configuration *encodes* the intended controls, not that AWS *enforces* them. | High | Phase 2: deploy a reduced-cost slice (log-archive + SCP tests) into a sandbox org, with the owner's approval. |
| L2 | Validated with **OpenTofu 1.10.7** and the OpenTofu-mirrored `hashicorp/aws` 6.25.0 provider. HashiCorp's release site and registry were blocked in the build sandbox. | Low | Re-run with Terraform 1.10+ when available. The HCL is compatible. |
| L3 | **Control Tower** is assumed to exist already. Terraform does not create the landing zone itself, and the `AWS-GR_*` control identifiers have not been checked against a live Control Tower catalog. | Medium | Validate the control ARNs in the sandbox. |
| L4 | ~~Break-glass activity recorded in us-east-1 missed~~ **FIXED** (commit `144e662`): a us-east-1 forwarder rule sends events to the home-region bus. Like other fixes, it is proven only with mocks | — | Verify in Phase 3 |
| L5 | No cross-region replication of the log bucket (CKV_AWS_144 suppressed). One-region durability is 11 9s, but a regional outage would block access to the logs. | Medium | Replicate to eu-central-2 (Zurich) with Object Lock. |
| L6 | The Network Firewall domain allowlist only inspects TLS SNI / HTTP Host. Encrypted Client Hello (ECH) or IP-literal connections fall through to the default drop rule, which is safe but can break things. | Low | Document the troubleshooting runbook. |
| L7 | Security Hub `linking_mode = ALL_REGIONS` while SCPs deny other regions. This is deliberate, for visibility, but it has a cost. | Low | Review it in the cost analysis. |
| L8 | GitHub Actions are referenced by **tag, not commit SHA**, because the SHAs could not be checked from the sandbox. | Medium (supply chain) | Pin to verified SHAs before using the workflow. |
| L9 | Diagram icons: the `diagrams` library has no Network Firewall icon, so the Firewall Manager icon stands in for it. | Cosmetic | — |
| L10 | Identity Center groups (`AWS-SecOps`, etc.) must already exist through SCIM from the IdP. The data lookups fail otherwise. | Low | Documented in the deployment steps. |
| L11 | Fixes V1–V4 from independent verification (resource ordering, RAM enablement, admin-account enablement order) **cannot be fully proved with mocks**. Mocked providers do not model AWS API ordering errors. | Medium | Proved only by the first real apply in Phase 3. |
| L12 | The cost analysis uses some *assumed* rates. The AWS price-list API was blocked in the build sandbox | Medium (commercial accuracy) | Confirm in the AWS Pricing Calculator |
| L13 | The demo was **not recorded**: the sandbox has no screen or microphone. The script is ready in `docs/demo-script.md` | — | Record it yourself |
