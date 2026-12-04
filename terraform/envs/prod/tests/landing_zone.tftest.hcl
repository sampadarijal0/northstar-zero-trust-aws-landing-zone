# Security-control unit tests for the Northstar landing zone.
# Mock data is identical for every alias (kept inline: OpenTofu has no shared mock files).
# Providers are MOCKED: these tests prove the configuration encodes the
# intended controls; they do NOT prove behaviour in a live AWS account.

mock_provider "aws" {
  alias = "management"

  mock_resource "aws_organizations_organizational_unit" {
    defaults = {
      id  = "ou-ab12-abcd1234"
      arn = "arn:aws:organizations::111111111111:ou/o-abcdef1234/ou-ab12-abcd1234"
    }
  }

  mock_resource "aws_securityhub_configuration_policy" {
    defaults = {
      id  = "a1b2c3d4-5678-90ab-cdef-111111111111"
      arn = "arn:aws:securityhub:eu-central-1:333333333333:configuration-policy/a1b2c3d4-5678-90ab-cdef-111111111111"
    }
  }

  mock_resource "aws_ram_resource_share" {
    defaults = {
      arn = "arn:aws:ram:eu-central-1:444444444444:resource-share/a1b2c3d4-5678-90ab-cdef-222222222222"
    }
  }

  mock_resource "aws_ssoadmin_permission_set" {
    defaults = {
      arn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef"
    }
  }

  mock_data "aws_identitystore_group" {
    defaults = {
      group_id = "a1b2c3d4-5678-90ab-cdef-333333333333"
    }
  }

  mock_resource "aws_networkfirewall_rule_group" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:stateful-rulegroup/mock"
    }
  }

  mock_resource "aws_networkfirewall_firewall_policy" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall-policy/mock"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
      arn        = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }

  mock_data "aws_organizations_organization" {
    defaults = {
      id  = "o-abcdef1234"
      arn = "arn:aws:organizations::111111111111:organization/o-abcdef1234"
      roots = [{
        id           = "r-ab12"
        arn          = "arn:aws:organizations::111111111111:root/o-abcdef1234/r-ab12"
        name         = "Root"
        policy_types = []
      }]
    }
  }

  mock_data "aws_ssoadmin_instances" {
    defaults = {
      arns               = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"]
      identity_store_ids = ["d-1234567890"]
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:eu-central-1:111111111111:key/00000000-0000-0000-0000-000000000000"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::northstar-mock-bucket"
    }
  }

  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:eu-central-1:111111111111:mock-topic"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:eu-central-1:111111111111:log-group:mock"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:eu-central-1:111111111111:rule/mock"
    }
  }

  mock_resource "aws_ec2_transit_gateway" {
    defaults = {
      arn = "arn:aws:ec2:eu-central-1:444444444444:transit-gateway/tgw-0123456789abcdef0"
    }
  }

  mock_resource "aws_networkfirewall_firewall" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall/mock"
      firewall_status = [{
        sync_states = [
          { availability_zone = "eu-central-1a", attachment = [{ endpoint_id = "vpce-0aaaaaaaaaaaaaaa1", subnet_id = "subnet-a", status = "READY", status_message = "" }] },
          { availability_zone = "eu-central-1b", attachment = [{ endpoint_id = "vpce-0bbbbbbbbbbbbbbb2", subnet_id = "subnet-b", status = "READY", status_message = "" }] },
        ]
        capacity_usage_summary                 = []
        transit_gateway_attachment_sync_states = []
        status                                 = "READY"
        configuration_sync_state_summary       = "IN_SYNC"
      }]
    }
  }
}
mock_provider "aws" {
  alias = "management_us_east_1"

  mock_resource "aws_organizations_organizational_unit" {
    defaults = {
      id  = "ou-ab12-abcd1234"
      arn = "arn:aws:organizations::111111111111:ou/o-abcdef1234/ou-ab12-abcd1234"
    }
  }

  mock_resource "aws_securityhub_configuration_policy" {
    defaults = {
      id  = "a1b2c3d4-5678-90ab-cdef-111111111111"
      arn = "arn:aws:securityhub:eu-central-1:333333333333:configuration-policy/a1b2c3d4-5678-90ab-cdef-111111111111"
    }
  }

  mock_resource "aws_ram_resource_share" {
    defaults = {
      arn = "arn:aws:ram:eu-central-1:444444444444:resource-share/a1b2c3d4-5678-90ab-cdef-222222222222"
    }
  }

  mock_resource "aws_ssoadmin_permission_set" {
    defaults = {
      arn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef"
    }
  }

  mock_data "aws_identitystore_group" {
    defaults = {
      group_id = "a1b2c3d4-5678-90ab-cdef-333333333333"
    }
  }

  mock_resource "aws_networkfirewall_rule_group" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:stateful-rulegroup/mock"
    }
  }

  mock_resource "aws_networkfirewall_firewall_policy" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall-policy/mock"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
      arn        = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }

  mock_data "aws_organizations_organization" {
    defaults = {
      id  = "o-abcdef1234"
      arn = "arn:aws:organizations::111111111111:organization/o-abcdef1234"
      roots = [{
        id           = "r-ab12"
        arn          = "arn:aws:organizations::111111111111:root/o-abcdef1234/r-ab12"
        name         = "Root"
        policy_types = []
      }]
    }
  }

  mock_data "aws_ssoadmin_instances" {
    defaults = {
      arns               = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"]
      identity_store_ids = ["d-1234567890"]
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:eu-central-1:111111111111:key/00000000-0000-0000-0000-000000000000"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::northstar-mock-bucket"
    }
  }

  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:eu-central-1:111111111111:mock-topic"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:eu-central-1:111111111111:log-group:mock"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:eu-central-1:111111111111:rule/mock"
    }
  }

  mock_resource "aws_ec2_transit_gateway" {
    defaults = {
      arn = "arn:aws:ec2:eu-central-1:444444444444:transit-gateway/tgw-0123456789abcdef0"
    }
  }

  mock_resource "aws_networkfirewall_firewall" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall/mock"
      firewall_status = [{
        sync_states = [
          { availability_zone = "eu-central-1a", attachment = [{ endpoint_id = "vpce-0aaaaaaaaaaaaaaa1", subnet_id = "subnet-a", status = "READY", status_message = "" }] },
          { availability_zone = "eu-central-1b", attachment = [{ endpoint_id = "vpce-0bbbbbbbbbbbbbbb2", subnet_id = "subnet-b", status = "READY", status_message = "" }] },
        ]
        capacity_usage_summary                 = []
        transit_gateway_attachment_sync_states = []
        status                                 = "READY"
        configuration_sync_state_summary       = "IN_SYNC"
      }]
    }
  }
}
mock_provider "aws" {
  alias = "log_archive"

  mock_resource "aws_organizations_organizational_unit" {
    defaults = {
      id  = "ou-ab12-abcd1234"
      arn = "arn:aws:organizations::111111111111:ou/o-abcdef1234/ou-ab12-abcd1234"
    }
  }

  mock_resource "aws_securityhub_configuration_policy" {
    defaults = {
      id  = "a1b2c3d4-5678-90ab-cdef-111111111111"
      arn = "arn:aws:securityhub:eu-central-1:333333333333:configuration-policy/a1b2c3d4-5678-90ab-cdef-111111111111"
    }
  }

  mock_resource "aws_ram_resource_share" {
    defaults = {
      arn = "arn:aws:ram:eu-central-1:444444444444:resource-share/a1b2c3d4-5678-90ab-cdef-222222222222"
    }
  }

  mock_resource "aws_ssoadmin_permission_set" {
    defaults = {
      arn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef"
    }
  }

  mock_data "aws_identitystore_group" {
    defaults = {
      group_id = "a1b2c3d4-5678-90ab-cdef-333333333333"
    }
  }

  mock_resource "aws_networkfirewall_rule_group" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:stateful-rulegroup/mock"
    }
  }

  mock_resource "aws_networkfirewall_firewall_policy" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall-policy/mock"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
      arn        = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }

  mock_data "aws_organizations_organization" {
    defaults = {
      id  = "o-abcdef1234"
      arn = "arn:aws:organizations::111111111111:organization/o-abcdef1234"
      roots = [{
        id           = "r-ab12"
        arn          = "arn:aws:organizations::111111111111:root/o-abcdef1234/r-ab12"
        name         = "Root"
        policy_types = []
      }]
    }
  }

  mock_data "aws_ssoadmin_instances" {
    defaults = {
      arns               = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"]
      identity_store_ids = ["d-1234567890"]
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:eu-central-1:111111111111:key/00000000-0000-0000-0000-000000000000"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::northstar-mock-bucket"
    }
  }

  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:eu-central-1:111111111111:mock-topic"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:eu-central-1:111111111111:log-group:mock"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:eu-central-1:111111111111:rule/mock"
    }
  }

  mock_resource "aws_ec2_transit_gateway" {
    defaults = {
      arn = "arn:aws:ec2:eu-central-1:444444444444:transit-gateway/tgw-0123456789abcdef0"
    }
  }

  mock_resource "aws_networkfirewall_firewall" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall/mock"
      firewall_status = [{
        sync_states = [
          { availability_zone = "eu-central-1a", attachment = [{ endpoint_id = "vpce-0aaaaaaaaaaaaaaa1", subnet_id = "subnet-a", status = "READY", status_message = "" }] },
          { availability_zone = "eu-central-1b", attachment = [{ endpoint_id = "vpce-0bbbbbbbbbbbbbbb2", subnet_id = "subnet-b", status = "READY", status_message = "" }] },
        ]
        capacity_usage_summary                 = []
        transit_gateway_attachment_sync_states = []
        status                                 = "READY"
        configuration_sync_state_summary       = "IN_SYNC"
      }]
    }
  }
}
mock_provider "aws" {
  alias = "security"

  mock_resource "aws_organizations_organizational_unit" {
    defaults = {
      id  = "ou-ab12-abcd1234"
      arn = "arn:aws:organizations::111111111111:ou/o-abcdef1234/ou-ab12-abcd1234"
    }
  }

  mock_resource "aws_securityhub_configuration_policy" {
    defaults = {
      id  = "a1b2c3d4-5678-90ab-cdef-111111111111"
      arn = "arn:aws:securityhub:eu-central-1:333333333333:configuration-policy/a1b2c3d4-5678-90ab-cdef-111111111111"
    }
  }

  mock_resource "aws_ram_resource_share" {
    defaults = {
      arn = "arn:aws:ram:eu-central-1:444444444444:resource-share/a1b2c3d4-5678-90ab-cdef-222222222222"
    }
  }

  mock_resource "aws_ssoadmin_permission_set" {
    defaults = {
      arn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef"
    }
  }

  mock_data "aws_identitystore_group" {
    defaults = {
      group_id = "a1b2c3d4-5678-90ab-cdef-333333333333"
    }
  }

  mock_resource "aws_networkfirewall_rule_group" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:stateful-rulegroup/mock"
    }
  }

  mock_resource "aws_networkfirewall_firewall_policy" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall-policy/mock"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
      arn        = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }

  mock_data "aws_organizations_organization" {
    defaults = {
      id  = "o-abcdef1234"
      arn = "arn:aws:organizations::111111111111:organization/o-abcdef1234"
      roots = [{
        id           = "r-ab12"
        arn          = "arn:aws:organizations::111111111111:root/o-abcdef1234/r-ab12"
        name         = "Root"
        policy_types = []
      }]
    }
  }

  mock_data "aws_ssoadmin_instances" {
    defaults = {
      arns               = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"]
      identity_store_ids = ["d-1234567890"]
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:eu-central-1:111111111111:key/00000000-0000-0000-0000-000000000000"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::northstar-mock-bucket"
    }
  }

  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:eu-central-1:111111111111:mock-topic"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:eu-central-1:111111111111:log-group:mock"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:eu-central-1:111111111111:rule/mock"
    }
  }

  mock_resource "aws_ec2_transit_gateway" {
    defaults = {
      arn = "arn:aws:ec2:eu-central-1:444444444444:transit-gateway/tgw-0123456789abcdef0"
    }
  }

  mock_resource "aws_networkfirewall_firewall" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall/mock"
      firewall_status = [{
        sync_states = [
          { availability_zone = "eu-central-1a", attachment = [{ endpoint_id = "vpce-0aaaaaaaaaaaaaaa1", subnet_id = "subnet-a", status = "READY", status_message = "" }] },
          { availability_zone = "eu-central-1b", attachment = [{ endpoint_id = "vpce-0bbbbbbbbbbbbbbb2", subnet_id = "subnet-b", status = "READY", status_message = "" }] },
        ]
        capacity_usage_summary                 = []
        transit_gateway_attachment_sync_states = []
        status                                 = "READY"
        configuration_sync_state_summary       = "IN_SYNC"
      }]
    }
  }
}
mock_provider "aws" {
  alias = "network"

  mock_resource "aws_organizations_organizational_unit" {
    defaults = {
      id  = "ou-ab12-abcd1234"
      arn = "arn:aws:organizations::111111111111:ou/o-abcdef1234/ou-ab12-abcd1234"
    }
  }

  mock_resource "aws_securityhub_configuration_policy" {
    defaults = {
      id  = "a1b2c3d4-5678-90ab-cdef-111111111111"
      arn = "arn:aws:securityhub:eu-central-1:333333333333:configuration-policy/a1b2c3d4-5678-90ab-cdef-111111111111"
    }
  }

  mock_resource "aws_ram_resource_share" {
    defaults = {
      arn = "arn:aws:ram:eu-central-1:444444444444:resource-share/a1b2c3d4-5678-90ab-cdef-222222222222"
    }
  }

  mock_resource "aws_ssoadmin_permission_set" {
    defaults = {
      arn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef"
    }
  }

  mock_data "aws_identitystore_group" {
    defaults = {
      group_id = "a1b2c3d4-5678-90ab-cdef-333333333333"
    }
  }

  mock_resource "aws_networkfirewall_rule_group" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:stateful-rulegroup/mock"
    }
  }

  mock_resource "aws_networkfirewall_firewall_policy" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall-policy/mock"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
      arn        = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }

  mock_data "aws_organizations_organization" {
    defaults = {
      id  = "o-abcdef1234"
      arn = "arn:aws:organizations::111111111111:organization/o-abcdef1234"
      roots = [{
        id           = "r-ab12"
        arn          = "arn:aws:organizations::111111111111:root/o-abcdef1234/r-ab12"
        name         = "Root"
        policy_types = []
      }]
    }
  }

  mock_data "aws_ssoadmin_instances" {
    defaults = {
      arns               = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"]
      identity_store_ids = ["d-1234567890"]
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:eu-central-1:111111111111:key/00000000-0000-0000-0000-000000000000"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::northstar-mock-bucket"
    }
  }

  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:eu-central-1:111111111111:mock-topic"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:eu-central-1:111111111111:log-group:mock"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:eu-central-1:111111111111:rule/mock"
    }
  }

  mock_resource "aws_ec2_transit_gateway" {
    defaults = {
      arn = "arn:aws:ec2:eu-central-1:444444444444:transit-gateway/tgw-0123456789abcdef0"
    }
  }

  mock_resource "aws_networkfirewall_firewall" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall/mock"
      firewall_status = [{
        sync_states = [
          { availability_zone = "eu-central-1a", attachment = [{ endpoint_id = "vpce-0aaaaaaaaaaaaaaa1", subnet_id = "subnet-a", status = "READY", status_message = "" }] },
          { availability_zone = "eu-central-1b", attachment = [{ endpoint_id = "vpce-0bbbbbbbbbbbbbbb2", subnet_id = "subnet-b", status = "READY", status_message = "" }] },
        ]
        capacity_usage_summary                 = []
        transit_gateway_attachment_sync_states = []
        status                                 = "READY"
        configuration_sync_state_summary       = "IN_SYNC"
      }]
    }
  }
}
mock_provider "aws" {
  alias = "payments_prod"

  mock_resource "aws_organizations_organizational_unit" {
    defaults = {
      id  = "ou-ab12-abcd1234"
      arn = "arn:aws:organizations::111111111111:ou/o-abcdef1234/ou-ab12-abcd1234"
    }
  }

  mock_resource "aws_securityhub_configuration_policy" {
    defaults = {
      id  = "a1b2c3d4-5678-90ab-cdef-111111111111"
      arn = "arn:aws:securityhub:eu-central-1:333333333333:configuration-policy/a1b2c3d4-5678-90ab-cdef-111111111111"
    }
  }

  mock_resource "aws_ram_resource_share" {
    defaults = {
      arn = "arn:aws:ram:eu-central-1:444444444444:resource-share/a1b2c3d4-5678-90ab-cdef-222222222222"
    }
  }

  mock_resource "aws_ssoadmin_permission_set" {
    defaults = {
      arn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef"
    }
  }

  mock_data "aws_identitystore_group" {
    defaults = {
      group_id = "a1b2c3d4-5678-90ab-cdef-333333333333"
    }
  }

  mock_resource "aws_networkfirewall_rule_group" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:stateful-rulegroup/mock"
    }
  }

  mock_resource "aws_networkfirewall_firewall_policy" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall-policy/mock"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
      arn        = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }

  mock_data "aws_organizations_organization" {
    defaults = {
      id  = "o-abcdef1234"
      arn = "arn:aws:organizations::111111111111:organization/o-abcdef1234"
      roots = [{
        id           = "r-ab12"
        arn          = "arn:aws:organizations::111111111111:root/o-abcdef1234/r-ab12"
        name         = "Root"
        policy_types = []
      }]
    }
  }

  mock_data "aws_ssoadmin_instances" {
    defaults = {
      arns               = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"]
      identity_store_ids = ["d-1234567890"]
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:eu-central-1:111111111111:key/00000000-0000-0000-0000-000000000000"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::northstar-mock-bucket"
    }
  }

  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:eu-central-1:111111111111:mock-topic"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:eu-central-1:111111111111:log-group:mock"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111111111111:role/mock"
    }
  }

  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:eu-central-1:111111111111:rule/mock"
    }
  }

  mock_resource "aws_ec2_transit_gateway" {
    defaults = {
      arn = "arn:aws:ec2:eu-central-1:444444444444:transit-gateway/tgw-0123456789abcdef0"
    }
  }

  mock_resource "aws_networkfirewall_firewall" {
    defaults = {
      arn = "arn:aws:network-firewall:eu-central-1:444444444444:firewall/mock"
      firewall_status = [{
        sync_states = [
          { availability_zone = "eu-central-1a", attachment = [{ endpoint_id = "vpce-0aaaaaaaaaaaaaaa1", subnet_id = "subnet-a", status = "READY", status_message = "" }] },
          { availability_zone = "eu-central-1b", attachment = [{ endpoint_id = "vpce-0bbbbbbbbbbbbbbb2", subnet_id = "subnet-b", status = "READY", status_message = "" }] },
        ]
        capacity_usage_summary                 = []
        transit_gateway_attachment_sync_states = []
        status                                 = "READY"
        configuration_sync_state_summary       = "IN_SYNC"
      }]
    }
  }
}

variables {
  accounts = {
    management    = "111111111111"
    log_archive   = "222222222222"
    security      = "333333333333"
    network       = "444444444444"
    payments_prod = "555555555555"
  }
  alert_emails = ["secops@northstar-dfs.example"]
}

# ---------------------------------------------------------------- governance --
run "scp_guardrails" {
  command = apply

  assert {
    condition     = length(module.org_governance.scp_ids) == 5
    error_message = "Expected 5 SCPs."
  }

  assert {
    condition = alltrue([
      for k, p in module.org_governance.scp_content : length(p) <= 5120
    ])
    error_message = "An SCP exceeds the 5,120 character AWS quota."
  }

  assert {
    condition     = jsondecode(module.org_governance.scp_content["region-restriction"]).Statement[0].Condition.StringNotEquals["aws:RequestedRegion"] == ["eu-central-1", "eu-central-2"]
    error_message = "Region restriction must allow only Frankfurt and Zurich."
  }

  assert {
    condition = contains(
      jsondecode(module.org_governance.scp_content["protect-security-baseline"]).Statement[0].Action,
      "network-firewall:Update*"
    )
    error_message = "Firewall policy/rule changes must be restricted to the pipeline."
  }

  assert {
    condition = !contains(
      jsondecode(module.org_governance.scp_content["region-restriction"]).Statement[0].NotAction,
      "guardduty:*"
    )
    error_message = "GuardDuty must not be exempted from the EU region restriction."
  }

  assert {
    condition = contains(
      jsondecode(module.org_governance.scp_content["protect-security-baseline"]).Statement[0].Action,
      "cloudtrail:StopLogging"
    )
    error_message = "Security baseline SCP must block cloudtrail:StopLogging."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(module.org_governance.scp_content["workload-baseline"]).Statement :
      s.Sid == "RequireImdsV2" && s.Condition.StringNotEquals["ec2:MetadataHttpTokens"] == "required"
    ])
    error_message = "Workload SCP must enforce IMDSv2."
  }
}

# --------------------------------------------------------------- log archive --
run "immutable_logging" {
  command = apply

  assert {
    condition     = module.log_archive.object_lock.mode == "COMPLIANCE" && module.log_archive.object_lock.days >= 365
    error_message = "Log bucket must use COMPLIANCE-mode Object Lock for >= 365 days."
  }

  assert {
    condition     = module.log_archive.public_access_blocked
    error_message = "All four S3 public access block settings must be true."
  }

  assert {
    condition     = module.log_archive.kms_rotation_enabled
    error_message = "KMS key rotation must be enabled."
  }

  assert {
    condition     = module.log_archive.versioning_status == "Enabled"
    error_message = "Versioning must be enabled (prerequisite for Object Lock)."
  }
}

# ----------------------------------------------------------------- detection --
run "detection_services" {
  command = apply

  assert {
    condition     = module.security_services.guardduty_auto_enable == "ALL"
    error_message = "GuardDuty must auto-enable for ALL organization members."
  }

  assert {
    condition     = length([for s in module.security_services.enabled_standards : s if strcontains(s, "cis-aws-foundations-benchmark/v/3.0.0")]) == 1
    error_message = "CIS AWS Foundations v3.0.0 must be enforced."
  }

  assert {
    condition     = module.security_services.securityhub_configuration_type == "CENTRAL"
    error_message = "Security Hub must use central configuration."
  }

  assert {
    condition     = length(module.org_trail.alarm_actions) == 1
    error_message = "CIS alarms must notify an SNS topic."
  }

  assert {
    condition     = module.org_trail.trail_settings.multi_region && module.org_trail.trail_settings.organization && module.org_trail.trail_settings.log_file_validation
    error_message = "Org trail must be multi-region, organization-wide, with log file validation."
  }
}

# ------------------------------------------------------------------ identity --
run "identity_controls" {
  command = apply

  assert {
    condition     = contains(module.identity.break_glass_forwarder_regions, "us-east-1")
    error_message = "Break-glass activity recorded in us-east-1 must be captured (V9)."
  }

  assert {
    condition     = length(module.identity.break_glass_user_arns) == 2
    error_message = "Exactly two break-glass users expected."
  }

  assert {
    condition     = alltrue([for d in values(module.identity.session_durations) : contains(["PT1H", "PT2H", "PT4H", "PT8H"], d)])
    error_message = "Permission-set sessions must be short-lived."
  }

  assert {
    condition     = module.identity.session_durations["PlatformEngineer"] == "PT2H"
    error_message = "Privileged PlatformEngineer sessions must be <= 2h."
  }
}

# ------------------------------------------------------------------- network --
run "network_inspection" {
  command = apply

  assert {
    condition     = module.network.tgw_settings.default_association == "disable" && module.network.tgw_settings.default_propagation == "disable"
    error_message = "TGW default route table association/propagation must be disabled (explicit segmentation)."
  }

  assert {
    condition     = module.network.inspection_attachment_appliance_mode == "enable"
    error_message = "Appliance mode must be enabled for symmetric firewall inspection."
  }

  assert {
    condition     = module.network.firewall_delete_protection
    error_message = "Network Firewall delete protection must be on."
  }

  assert {
    condition     = toset(module.network.stateful_default_actions) == toset(["aws:drop_established", "aws:alert_established"])
    error_message = "Firewall default must be deny (drop_established)."
  }

  assert {
    condition     = length(module.network.subnet_cidrs.tgw) == 2 && length(module.network.subnet_cidrs.firewall) == 2 && length(module.network.subnet_cidrs.public) == 2
    error_message = "Expected tgw/firewall/public subnets in each of 2 AZs."
  }

  assert {
    condition     = module.network.tgw_settings.auto_accept == "disable"
    error_message = "TGW must not auto-accept attachments (CKV_AWS_331)."
  }

  assert {
    condition     = module.network.ram_external_principals_allowed == false
    error_message = "TGW must not be shared outside the organization."
  }

  assert {
    condition     = module.payments_prod_vpc.default_route_target_is_tgw
    error_message = "Spoke default route must point at the TGW (no local internet egress)."
  }
}

# ------------------------------------------------------- negative test cases --
run "reject_non_frankfurt_region" {
  command = plan
  variables {
    region = "us-east-1"
  }
  expect_failures = [var.region]
}

run "reject_bad_account_id" {
  command = plan
  variables {
    accounts = {
      management    = "1111"
      log_archive   = "222222222222"
      security      = "333333333333"
      network       = "444444444444"
      payments_prod = "555555555555"
    }
  }
  expect_failures = [var.accounts]
}
