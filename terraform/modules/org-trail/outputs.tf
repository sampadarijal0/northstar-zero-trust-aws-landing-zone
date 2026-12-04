output "trail_arn" {
  description = "Organization trail ARN."
  value       = aws_cloudtrail.org.arn
}

output "log_group_name" {
  description = "CloudWatch Logs group receiving the trail."
  value       = aws_cloudwatch_log_group.trail.name
}

output "trail_settings" {
  description = "Key trail security settings."
  value = {
    multi_region        = aws_cloudtrail.org.is_multi_region_trail
    organization        = aws_cloudtrail.org.is_organization_trail
    log_file_validation = aws_cloudtrail.org.enable_log_file_validation
  }
}

output "alarm_actions" {
  description = "SNS topics wired to the CIS alarms."
  value       = var.alarm_sns_topic_arns
}
