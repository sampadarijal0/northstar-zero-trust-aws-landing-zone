# Module-level tests for SCP structure (mocked provider - no AWS calls).
mock_provider "aws" {
  mock_data "aws_organizations_organization" {
    defaults = {
      id    = "o-abcdef1234"
      roots = [{ id = "r-ab12", arn = "arn:aws:organizations::111111111111:root/o-abcdef1234/r-ab12", name = "Root", policy_types = [] }]
    }
  }
  mock_resource "aws_organizations_organizational_unit" {
    defaults = {
      id  = "ou-ab12-abcd1234"
      arn = "arn:aws:organizations::111111111111:ou/o-abcdef1234/ou-ab12-abcd1234"
    }
  }
}

variables {
  name_prefix     = "northstar"
  home_region     = "eu-central-1"
  allowed_regions = ["eu-central-1"]
}

run "rejects_non_eu_region" {
  command = plan
  variables { allowed_regions = ["eu-central-1", "us-east-1"] }
  expect_failures = [var.allowed_regions]
}

run "suspended_ou_denies_everything" {
  command = apply
  assert {
    condition     = jsondecode(output.scp_content["deny-all-suspended"]).Statement[0].Action == "*" && jsondecode(output.scp_content["deny-all-suspended"]).Statement[0].Effect == "Deny"
    error_message = "Suspended OU SCP must deny all actions."
  }
}

run "control_tower_controls_optional" {
  command = plan
  variables { enable_control_tower_controls = false }
  assert {
    condition     = length(output.scp_ids) == 5
    error_message = "SCPs must not depend on Control Tower being enabled."
  }
}
