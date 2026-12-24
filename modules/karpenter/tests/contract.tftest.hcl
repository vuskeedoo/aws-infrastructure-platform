mock_provider "aws" {}

mock_provider "helm" {}

run "interruption" {
  command = plan

  variables {
    cluster = "example"
  }

  assert {
    condition     = length(aws_cloudwatch_event_target.queue) == 5 && aws_sqs_queue.notice.sqs_managed_sse_enabled
    error_message = "Interruption events or encryption missing"
  }

  assert {
    condition     = length(aws_iam_policy.controller) == 6
    error_message = "Missing controller policy"
  }
}
