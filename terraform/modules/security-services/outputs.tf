output "guardduty_detector_id" {
  description = "GuardDuty detector ID in the security tooling account."
  value       = aws_guardduty_detector.this.id
}

output "security_alerts_topic_arn" {
  description = "SNS topic for high-severity security alerts."
  value       = aws_sns_topic.security_alerts.arn
}

output "enabled_standards" {
  description = "Security Hub standards enforced org-wide."
  value       = local.standards
}

output "guardduty_auto_enable" {
  description = "GuardDuty organization auto-enable mode."
  value       = aws_guardduty_organization_configuration.this.auto_enable_organization_members
}

output "securityhub_configuration_type" {
  description = "Security Hub organization configuration type."
  value       = aws_securityhub_organization_configuration.this.organization_configuration[0].configuration_type
}
