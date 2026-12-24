mock_provider "aws" {}

run "encrypted" {
  command = plan

  variables {
    cluster    = "demo"
    role_arn   = "arn:aws:iam::111122223333:role/nodes"
    subnet_ids = ["subnet-12345678", "subnet-87654321"]
    name       = "system"

    settings = {
      "instance_types" = ["m6i.large", "m6a.large"]
      "min_size"       = 2
      "max_size"       = 4
      "desired_size"   = 2
      "labels"         = { "workload" = "system" }
    }
  }

  assert {
    condition     = aws_launch_template.node.metadata_options[0].http_tokens == "required"
    error_message = "IMDS tokens required"
  }
}

run "scheduled" {
  command = plan

  variables {
    cluster    = "demo"
    role_arn   = "arn:aws:iam::111122223333:role/nodes"
    subnet_ids = ["subnet-12345678", "subnet-87654321"]
    name       = "system"

    settings = {
      "instance_types" = ["m6i.large", "m6a.large"]
      "min_size"       = 2
      "max_size"       = 4
      "desired_size"   = 2
      "labels"         = { "workload" = "system" }
      "schedules" = {
        "weekday" = {
          "cron"     = "0 8 * * 1-5"
          "desired"  = 3
          "timezone" = "America/Los_Angeles"
        }
      }
    }
  }

  assert {
    condition     = length(aws_autoscaling_schedule.window) == 1
    error_message = "Missing schedule"
  }
}

run "bad_bounds" {
  command = plan

  variables {
    cluster    = "demo"
    role_arn   = "arn:aws:iam::111122223333:role/nodes"
    subnet_ids = ["subnet-12345678", "subnet-87654321"]
    name       = "system"

    settings = {
      "instance_types" = ["m6i.large", "m6a.large"]
      "min_size"       = 2
      "max_size"       = 4
      "desired_size"   = 6
      "labels"         = { "workload" = "system" }
    }
  }

  expect_failures = [aws_launch_template.node]
}
