# Module-level input validation tests (mocked provider - no AWS calls).
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "222222222222" }
  }
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
  mock_resource "aws_kms_key" {
    defaults = { arn = "arn:aws:kms:eu-central-1:222222222222:key/00000000-0000-0000-0000-000000000000" }
  }
  mock_resource "aws_s3_bucket" {
    defaults = { arn = "arn:aws:s3:::mock" }
  }
}

variables {
  name_prefix           = "northstar"
  region                = "eu-central-1"
  management_account_id = "111111111111"
  organization_id       = "o-abcdef1234"
  org_trail_name        = "northstar-org-trail"
}

run "accepts_baseline" {
  command = plan
}

run "rejects_retention_below_365_days" {
  command = plan
  variables { object_lock_days = 30 }
  expect_failures = [var.object_lock_days]
}

run "rejects_invalid_lock_mode" {
  command = plan
  variables { object_lock_mode = "NONE" }
  expect_failures = [var.object_lock_mode]
}

run "rejects_bad_org_id" {
  command = plan
  variables { organization_id = "org-123" }
  expect_failures = [var.organization_id]
}

run "bucket_name_is_account_and_region_scoped" {
  command = apply
  assert {
    condition     = output.bucket_name == "northstar-org-logs-222222222222-eu-central-1"
    error_message = "Bucket name must embed account and region to avoid squatting/collisions."
  }
}
