mock_provider "aws" {}

run "retention" {
  command = plan

  variables {
    cluster     = "demo"
    sns_key_arn = "arn:aws:kms:us-west-2:111122223333:key/11111111-1111-1111-1111-111111111111"
  }

  assert {
    condition     = alltrue([for g in aws_cloudwatch_log_group.containers : g.retention_in_days == 30])
    error_message = "Missing retention"
  }

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.cluster) == 6
    error_message = "Alarm coverage"
  }
}
