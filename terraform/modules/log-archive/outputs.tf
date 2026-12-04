output "bucket_name" {
  description = "Organization log bucket name."
  value       = aws_s3_bucket.logs.bucket
  # Consumers (org trail, flow logs) must not start writing before the policy exists.
  depends_on = [aws_s3_bucket_policy.logs, aws_s3_bucket_object_lock_configuration.logs]
}

output "bucket_arn" {
  description = "Organization log bucket ARN."
  value       = aws_s3_bucket.logs.arn
  depends_on  = [aws_s3_bucket_policy.logs]
}

output "kms_key_arn" {
  description = "Log archive KMS key ARN."
  value       = aws_kms_key.logs.arn
}

output "object_lock" {
  description = "Effective Object Lock default retention."
  value = {
    mode = one(aws_s3_bucket_object_lock_configuration.logs.rule[0].default_retention).mode
    days = one(aws_s3_bucket_object_lock_configuration.logs.rule[0].default_retention).days
  }
}

output "public_access_blocked" {
  description = "True when all four public access block settings are enabled."
  value = alltrue([
    aws_s3_bucket_public_access_block.logs.block_public_acls,
    aws_s3_bucket_public_access_block.logs.block_public_policy,
    aws_s3_bucket_public_access_block.logs.ignore_public_acls,
    aws_s3_bucket_public_access_block.logs.restrict_public_buckets,
  ])
}

output "kms_rotation_enabled" {
  description = "KMS rotation status."
  value       = aws_kms_key.logs.enable_key_rotation
}

output "versioning_status" {
  description = "Log bucket versioning status."
  value       = aws_s3_bucket_versioning.logs.versioning_configuration[0].status
}
