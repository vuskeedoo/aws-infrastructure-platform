output "log_groups" {
  description = "Log groups"
  value       = keys(aws_cloudwatch_log_group.containers)
}

output "topic_arn" {
  description = "Topic arn"
  value       = aws_sns_topic.alerts.arn
}
