"""Generates the Northstar landing zone architecture diagrams (PNG) from code."""
from diagrams import Cluster, Diagram, Edge
from diagrams.aws.management import Organizations, ControlTower, Cloudtrail, Cloudwatch
from diagrams.aws.security import (SingleSignOn, Guardduty, SecurityHub, KMS, IAM,
                                   FirewallManager as NetworkFirewall, IAMAccessAnalyzer)
from diagrams.aws.management import Cloudtrail
from diagrams.aws.storage import S3
from diagrams.aws.network import TransitGateway, NATGateway, InternetGateway, VPC
from diagrams.aws.integration import SNS, Eventbridge
from diagrams.onprem.identity import Dex
from diagrams.onprem.vcs import Github

graph = {"fontsize": "20", "pad": "0.4", "splines": "ortho", "nodesep": "0.6", "ranksep": "0.9"}

with Diagram("Northstar DFS - Zero-Trust AWS Landing Zone (eu-central-1)",
             filename="01-landing-zone-overview", show=False, direction="LR", graph_attr=graph):
    idp = Dex("Entra ID (IdP)\nSAML + SCIM")
    gha = Github("GitHub Actions\nOIDC")

    with Cluster("AWS Organization - Management account"):
        ct = ControlTower("Control Tower")
        org = Organizations("OUs + 5 SCPs")
        sso = SingleSignOn("IAM Identity Center\n4 permission sets")
        bg = IAM("Break-glass x2\nMFA + alert")
        trail = Cloudtrail("Org trail\nmulti-region")
        cwl = Cloudwatch("CIS metric\nalarms")

    with Cluster("Security OU"):
        with Cluster("Log Archive account"):
            kms = KMS("CMK\nrotation")
            s3 = S3("Org logs\nObject Lock\nCOMPLIANCE 365d")
        with Cluster("Security Tooling account (delegated admin)"):
            gd = Guardduty("GuardDuty\nauto-enable ALL")
            sh = SecurityHub("Security Hub\nFSBP + CIS 3.0")
            aa = IAMAccessAnalyzer("Access Analyzer\nORG")
            eb = Eventbridge("High/Critical")
            sns = SNS("SecOps alerts\n(KMS)")

    with Cluster("Infrastructure OU - Network account"):
        tgw = TransitGateway("Transit Gateway\nno auto-accept")
        with Cluster("Inspection VPC 100.64.0.0/22 (2 AZ)"):
            nfw = NetworkFirewall("Network Firewall\ndefault DROP\nFQDN allowlist")
            nat = NATGateway("NAT GW")
            igw = InternetGateway("IGW")

    with Cluster("Workloads OU / Prod - payments-prod account"):
        spoke = VPC("Spoke VPC 10.10.0.0/16\nprivate only, 0/0 -> TGW")

    idp >> Edge(label="federation") >> sso
    gha >> Edge(label="AssumeRoleWithWebIdentity", style="dashed") >> org
    ct - org
    trail >> Edge(label="SSE-KMS") >> s3
    kms - s3
    trail >> cwl
    gd >> sh >> eb >> sns
    spoke >> Edge(color="darkgreen", label="all traffic") >> tgw >> nfw >> nat >> igw
    spoke >> Edge(style="dotted", label="flow logs") >> s3

with Diagram("Northstar - Egress & East-West Inspection Path",
             filename="02-traffic-flow", show=False, direction="LR", graph_attr=graph):
    with Cluster("payments-prod spoke"):
        app = VPC("app subnet")
    tgw_rt = TransitGateway("TGW RT 'spokes'\n0.0.0.0/0 -> inspection")
    with Cluster("Inspection VPC (per AZ, appliance mode)"):
        tgw_sub = VPC("TGW subnet\n0/0 -> FW endpoint")
        fw = NetworkFirewall("FW endpoint\nstrict order:\n100 east-west allow\n200 FQDN allowlist\ndefault drop")
        fw_sub = NATGateway("FW subnet\n0/0 -> NAT\n10/8 -> TGW")
        pub = InternetGateway("Public subnet\n0/0 -> IGW\n10/8 -> FW endpoint")
    tgw_rt_i = TransitGateway("TGW RT 'inspection'\nspoke CIDRs propagated")
    with Cluster("shared-services spoke"):
        svc = VPC("API :443")

    app >> tgw_rt >> tgw_sub >> fw
    fw >> Edge(label="internet") >> fw_sub >> pub
    fw >> Edge(label="east-west", color="darkorange") >> tgw_rt_i >> svc
