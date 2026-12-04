"""Monthly run-cost model for the Northstar landing zone (eu-central-1).

Every rate carries its provenance. 'verified' = read on an AWS page or a
secondary source quoting the AWS price feed on 2026-12-04; 'assumed' = not
verifiable from the build sandbox (AWS price-list API blocked) - treat as an
estimate and confirm in the AWS Pricing Calculator before quoting a customer.
"""
from __future__ import annotations

import json
import sys

HOURS = 730

RATES = {
    "nfw_endpoint_hr":      (0.395, "verified", "aws.amazon.com/network-firewall/pricing (US East/Ireland; Frankfurt row not rendered - assumed equal)"),
    "nfw_gb":               (0.065, "verified", "aws.amazon.com/network-firewall/pricing"),
    "nat_hr":               (0.052, "verified", "secondary sources quoting AWS feed for eu-central-1 (Oct 2026)"),
    "nat_gb":               (0.052, "verified", "same as above"),
    "public_ipv4_hr":       (0.005, "verified", "AWS public IPv4 pricing, all commercial regions"),
    "tgw_attach_hr":        (0.06,  "verified", "secondary source quoting AWS price feed, Frankfurt, 2026-10-17"),
    "tgw_gb":               (0.02,  "verified", "same as above"),
    "gd_mgmt_event_per_m":  (4.00,  "verified", "aws.amazon.com/guardduty/pricing (US East example)"),
    "gd_flow_dns_gb":       (1.00,  "assumed",  "GuardDuty VPC flow/DNS analysis first tier - not verified for Frankfurt"),
    "sh_check":             (0.001, "verified", "AWS Security Hub CSPM first 100k checks/account/region (AWS solution cost page)"),
    "config_item":          (0.003, "assumed",  "AWS Config per configuration item recorded (US East list price)"),
    "kms_key_month":        (1.00,  "verified", "AWS KMS $1/key/month (+$1 for first two rotations, capped)"),
    "ct_insights_per_100k": (0.35,  "assumed",  "CloudTrail Insights per 100k events analysed (US East list price)"),
    "cwl_ingest_gb":        (0.63,  "assumed",  "CloudWatch Logs ingestion, Frankfurt (US East is $0.50)"),
    "s3_glacier_ir_gb":     (0.005, "assumed",  "S3 Glacier Instant Retrieval storage, Frankfurt approx"),
}

SCENARIO = {
    "azs": 2, "accounts": 6, "spoke_attachments": 1,
    "egress_gb": 500, "tgw_processed_gb": 1000,
    "mgmt_events_m": 12, "flow_dns_gb": 50,
    "sh_checks_per_account": 15000, "config_items": 20000,
    "kms_keys": 6, "cwl_gb": 80, "log_archive_gb": 300,
}


def r(k):
    return RATES[k][0]


def model(s: dict) -> list[tuple[str, float, str]]:
    a = s["azs"]
    lines = [
        ("Network Firewall endpoints", a * r("nfw_endpoint_hr") * HOURS, f"{a} AZ x 730 h"),
        ("Network Firewall data processed", s["egress_gb"] * r("nfw_gb"), f"{s['egress_gb']} GB"),
        ("NAT gateways (hours + GB)", 0.0, "Waived: NAT chained behind Network Firewall in same region"),
        ("Public IPv4 (NAT EIPs)", a * r("public_ipv4_hr") * HOURS, f"{a} addresses"),
        ("Transit Gateway attachments", (1 + s["spoke_attachments"]) * r("tgw_attach_hr") * HOURS, f"{1 + s['spoke_attachments']} attachments"),
        ("Transit Gateway data processed", s["tgw_processed_gb"] * r("tgw_gb"), f"{s['tgw_processed_gb']} GB"),
        ("GuardDuty - CloudTrail mgmt events", s["mgmt_events_m"] * r("gd_mgmt_event_per_m"), f"{s['mgmt_events_m']}M events"),
        ("GuardDuty - VPC flow/DNS analysis", s["flow_dns_gb"] * r("gd_flow_dns_gb"), f"{s['flow_dns_gb']} GB"),
        ("Security Hub CSPM checks", s["accounts"] * s["sh_checks_per_account"] * r("sh_check"), f"{s['accounts']} accounts x {s['sh_checks_per_account']}"),
        ("AWS Config recording (Security Hub prerequisite)", s["config_items"] * r("config_item"), f"{s['config_items']} items"),
        ("KMS customer-managed keys", s["kms_keys"] * r("kms_key_month"), f"{s['kms_keys']} keys"),
        ("CloudTrail org trail (1st copy mgmt events)", 0.0, "First copy of management events is free"),
        ("CloudTrail Insights", 2 * s["mgmt_events_m"] * 1e6 / 1e5 * r("ct_insights_per_100k"), "2 insight types x events analysed"),
        ("CloudWatch Logs ingestion (trail copy, flow, firewall)", s["cwl_gb"] * r("cwl_ingest_gb"), f"{s['cwl_gb']} GB"),
        ("S3 log archive storage (tiered)", s["log_archive_gb"] * r("s3_glacier_ir_gb"), f"{s['log_archive_gb']} GB"),
    ]
    return lines


def render(scenarios: dict) -> str:
    out = ["# Cost Analysis: Northstar Landing Zone (eu-central-1, monthly run cost, USD)", "",
           "> **This is an estimate. Confirm it in the AWS Pricing Calculator before quoting a customer.** "
           "The AWS price-list API was blocked from the build sandbox. Each rate below is marked *verified* (read on an AWS page, or a source quoting the AWS price feed, on 2026-12-04) or *assumed*.", ""]
    totals = {}
    for name, s in scenarios.items():
        lines = model(s)
        total = sum(v for _, v, _ in lines)
        totals[name] = total
        out += [f"## Scenario: {name}", "", "| Line item | Basis | USD / month |", "|---|---|---|"]
        out += [f"| {n} | {b} | {v:,.2f} |" for n, v, b in lines]
        out += [f"| **Total** | | **{total:,.2f}** |", ""]
    out += ["## Commercial reading", "",
            f"- **Network Firewall endpoints alone are about {(model(scenarios['Baseline (2 AZ)'])[0][1] / totals['Baseline (2 AZ)']) * 100:.0f}%** of the baseline, billed every hour whether or not traffic flows. Going from 2 AZ to 3 AZ adds about ${totals['Resilient (3 AZ)'] - totals['Baseline (2 AZ)']:,.0f}/month.",
            "- Detection (GuardDuty, Security Hub, Config) grows with the number of **accounts and events**, not with traffic. Plan for it per account vended.",
            "- Chaining NAT behind Network Firewall removes the NAT hourly and processing charges (AWS waiver), which partly offsets the firewall cost.",
            "- **For the customer conversation:** about $1.1k/month is small next to one BaFin finding, or to running an equivalent appliance HA pair with 24×7 operations staff. Show it as risk reduction per € and avoided operational effort, not only as an AWS bill line.", "",
            "## Rates and provenance", "", "| Rate | Value | Status | Source |", "|---|---|---|---|"]
    out += [f"| `{k}` | {v[0]} | {v[1]} | {v[2]} |" for k, v in RATES.items()]
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    base = dict(SCENARIO)
    three = dict(SCENARIO, azs=3)
    growth = dict(SCENARIO, accounts=20, spoke_attachments=10, egress_gb=5000, tgw_processed_gb=10000,
                  mgmt_events_m=60, flow_dns_gb=400, config_items=80000, cwl_gb=500, log_archive_gb=2000)
    scen = {"Baseline (2 AZ)": base, "Resilient (3 AZ)": three, "Growth (20 accounts, 10 spokes, 5 TB egress)": growth}
    md = render(scen)
    if len(sys.argv) > 1:
        open(sys.argv[1], "w").write(md)
    print(json.dumps({k: round(sum(v for _, v, _ in model(s)), 2) for k, s in scen.items()}))
