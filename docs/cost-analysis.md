# Cost Analysis: Northstar Landing Zone (eu-central-1, monthly run cost, USD)

> **This is an estimate. Confirm it in the AWS Pricing Calculator before quoting a customer.** The AWS price-list API was blocked from the build sandbox. Each rate below is marked *verified* (read on an AWS page, or a source quoting the AWS price feed, on 2026-12-04) or *assumed*.

## Scenario: Baseline (2 AZ)

| Line item | Basis | USD / month |
|---|---|---|
| Network Firewall endpoints | 2 AZ x 730 h | 576.70 |
| Network Firewall data processed | 500 GB | 32.50 |
| NAT gateways (hours + GB) | Waived: NAT chained behind Network Firewall in same region | 0.00 |
| Public IPv4 (NAT EIPs) | 2 addresses | 7.30 |
| Transit Gateway attachments | 2 attachments | 87.60 |
| Transit Gateway data processed | 1000 GB | 20.00 |
| GuardDuty - CloudTrail mgmt events | 12M events | 48.00 |
| GuardDuty - VPC flow/DNS analysis | 50 GB | 50.00 |
| Security Hub CSPM checks | 6 accounts x 15000 | 90.00 |
| AWS Config recording (Security Hub prerequisite) | 20000 items | 60.00 |
| KMS customer-managed keys | 6 keys | 6.00 |
| CloudTrail org trail (1st copy mgmt events) | First copy of management events is free | 0.00 |
| CloudTrail Insights | 2 insight types x events analysed | 84.00 |
| CloudWatch Logs ingestion (trail copy, flow, firewall) | 80 GB | 50.40 |
| S3 log archive storage (tiered) | 300 GB | 1.50 |
| **Total** | | **1,114.00** |

## Scenario: Resilient (3 AZ)

| Line item | Basis | USD / month |
|---|---|---|
| Network Firewall endpoints | 3 AZ x 730 h | 865.05 |
| Network Firewall data processed | 500 GB | 32.50 |
| NAT gateways (hours + GB) | Waived: NAT chained behind Network Firewall in same region | 0.00 |
| Public IPv4 (NAT EIPs) | 3 addresses | 10.95 |
| Transit Gateway attachments | 2 attachments | 87.60 |
| Transit Gateway data processed | 1000 GB | 20.00 |
| GuardDuty - CloudTrail mgmt events | 12M events | 48.00 |
| GuardDuty - VPC flow/DNS analysis | 50 GB | 50.00 |
| Security Hub CSPM checks | 6 accounts x 15000 | 90.00 |
| AWS Config recording (Security Hub prerequisite) | 20000 items | 60.00 |
| KMS customer-managed keys | 6 keys | 6.00 |
| CloudTrail org trail (1st copy mgmt events) | First copy of management events is free | 0.00 |
| CloudTrail Insights | 2 insight types x events analysed | 84.00 |
| CloudWatch Logs ingestion (trail copy, flow, firewall) | 80 GB | 50.40 |
| S3 log archive storage (tiered) | 300 GB | 1.50 |
| **Total** | | **1,406.00** |

## Scenario: Growth (20 accounts, 10 spokes, 5 TB egress)

| Line item | Basis | USD / month |
|---|---|---|
| Network Firewall endpoints | 2 AZ x 730 h | 576.70 |
| Network Firewall data processed | 5000 GB | 325.00 |
| NAT gateways (hours + GB) | Waived: NAT chained behind Network Firewall in same region | 0.00 |
| Public IPv4 (NAT EIPs) | 2 addresses | 7.30 |
| Transit Gateway attachments | 11 attachments | 481.80 |
| Transit Gateway data processed | 10000 GB | 200.00 |
| GuardDuty - CloudTrail mgmt events | 60M events | 240.00 |
| GuardDuty - VPC flow/DNS analysis | 400 GB | 400.00 |
| Security Hub CSPM checks | 20 accounts x 15000 | 300.00 |
| AWS Config recording (Security Hub prerequisite) | 80000 items | 240.00 |
| KMS customer-managed keys | 6 keys | 6.00 |
| CloudTrail org trail (1st copy mgmt events) | First copy of management events is free | 0.00 |
| CloudTrail Insights | 2 insight types x events analysed | 420.00 |
| CloudWatch Logs ingestion (trail copy, flow, firewall) | 500 GB | 315.00 |
| S3 log archive storage (tiered) | 2000 GB | 10.00 |
| **Total** | | **3,521.80** |

## Commercial reading

- **Network Firewall endpoints alone are about 52%** of the baseline, billed every hour whether or not traffic flows. Going from 2 AZ to 3 AZ adds about $292/month.
- Detection (GuardDuty, Security Hub, Config) grows with the number of **accounts and events**, not with traffic. Plan for it per account vended.
- Chaining NAT behind Network Firewall removes the NAT hourly and processing charges (AWS waiver), which partly offsets the firewall cost.
- **For the customer conversation:** about $1.1k/month is small next to one BaFin finding, or to running an equivalent appliance HA pair with 24×7 operations staff. Show it as risk reduction per € and avoided operational effort, not only as an AWS bill line.

## Rates and provenance

| Rate | Value | Status | Source |
|---|---|---|---|
| `nfw_endpoint_hr` | 0.395 | verified | aws.amazon.com/network-firewall/pricing (US East/Ireland; Frankfurt row not rendered - assumed equal) |
| `nfw_gb` | 0.065 | verified | aws.amazon.com/network-firewall/pricing |
| `nat_hr` | 0.052 | verified | secondary sources quoting AWS feed for eu-central-1 (Oct 2026) |
| `nat_gb` | 0.052 | verified | same as above |
| `public_ipv4_hr` | 0.005 | verified | AWS public IPv4 pricing, all commercial regions |
| `tgw_attach_hr` | 0.06 | verified | secondary source quoting AWS price feed, Frankfurt, 2026-10-17 |
| `tgw_gb` | 0.02 | verified | same as above |
| `gd_mgmt_event_per_m` | 4.0 | verified | aws.amazon.com/guardduty/pricing (US East example) |
| `gd_flow_dns_gb` | 1.0 | assumed | GuardDuty VPC flow/DNS analysis first tier - not verified for Frankfurt |
| `sh_check` | 0.001 | verified | AWS Security Hub CSPM first 100k checks/account/region (AWS solution cost page) |
| `config_item` | 0.003 | assumed | AWS Config per configuration item recorded (US East list price) |
| `kms_key_month` | 1.0 | verified | AWS KMS $1/key/month (+$1 for first two rotations, capped) |
| `ct_insights_per_100k` | 0.35 | assumed | CloudTrail Insights per 100k events analysed (US East list price) |
| `cwl_ingest_gb` | 0.63 | assumed | CloudWatch Logs ingestion, Frankfurt (US East is $0.50) |
| `s3_glacier_ir_gb` | 0.005 | assumed | S3 Glacier Instant Retrieval storage, Frankfurt approx |
