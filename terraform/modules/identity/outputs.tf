output "permission_set_arns" {
  description = "Permission set ARNs keyed by name."
  value       = { for k, v in aws_ssoadmin_permission_set.this : k => v.arn }
}

output "break_glass_user_arns" {
  description = "Break-glass IAM user ARNs."
  value       = [for u in aws_iam_user.break_glass : u.arn]
}

output "break_glass_alert_topic_arn" {
  description = "Management-account security alert topic (break-glass use + CIS alarms)."
  value       = aws_sns_topic.break_glass_alerts.arn
}

output "session_durations" {
  description = "Session duration per permission set."
  value       = { for k, v in aws_ssoadmin_permission_set.this : k => v.session_duration }
}

output "break_glass_forwarder_regions" {
  description = "Regions where break-glass events are captured."
  value       = [data.aws_region.home.region, "us-east-1"]
}
