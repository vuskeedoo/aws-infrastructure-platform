output "alarms" {

  description = "Alarms"
  value       = keys(aws_cloudwatch_metric_alarm.db)
}
