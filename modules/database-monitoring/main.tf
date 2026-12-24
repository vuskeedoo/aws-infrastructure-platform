resource "aws_cloudwatch_metric_alarm" "db" {
  for_each            = var.thresholds
  alarm_name          = "${var.identifier}-${each.key}"
  namespace           = "AWS/RDS"
  metric_name         = each.key
  dimensions          = { DBInstanceIdentifier = var.identifier }
  threshold           = each.value
  comparison_operator = startswith(each.key, "Free") ? "LessThanThreshold" : "GreaterThanThreshold"
  statistic           = "Average"
  evaluation_periods  = 3
  period              = 300
  treat_missing_data  = "missing"
  alarm_actions       = [var.topic_arn]
  ok_actions          = [var.topic_arn]
  tags                = var.tags
}
