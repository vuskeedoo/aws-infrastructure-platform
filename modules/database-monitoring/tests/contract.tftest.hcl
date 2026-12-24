mock_provider "aws" {}

run "memory" {
  command = plan

  variables {
    identifier = "demo"
    topic_arn  = "arn:aws:sns:us-west-2:111122223333:topic"
  }

  assert {
    condition     = aws_cloudwatch_metric_alarm.db["FreeableMemory"].comparison_operator == "LessThanThreshold"
    error_message = "Low memory must alert"
  }
}
