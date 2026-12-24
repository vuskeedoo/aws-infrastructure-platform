mock_provider "aws" {}

run "private" {
  command = plan

  variables {
    name           = "orders"
    environment    = "prod"
    engine_version = "16.6"
    family         = "postgres16"
    subnet_ids     = ["subnet-12345678", "subnet-87654321"]
    zones          = ["us-west-2a", "us-west-2b"]
    vpc_id         = "vpc-12345678"
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.client) == 0
    error_message = "No implied access"
  }
}

run "single_prod" {
  command = plan

  variables {
    name           = "orders"
    environment    = "prod"
    engine_version = "16.6"
    family         = "postgres16"
    subnet_ids     = ["subnet-12345678", "subnet-87654321"]
    zones          = ["us-west-2a", "us-west-2b"]
    vpc_id         = "vpc-12345678"
    topology       = "single"
  }

  expect_failures = [aws_db_subnet_group.this]
}

run "proxy_pause" {
  command = plan

  variables {
    name            = "orders"
    environment     = "dev"
    engine_version  = "16.6"
    family          = "aurora-postgresql16"
    subnet_ids      = ["subnet-12345678", "subnet-87654321"]
    zones           = ["us-west-2a", "us-west-2b"]
    vpc_id          = "vpc-12345678"
    deployment_type = "aurora"

    serverless = {
      "min"           = 0
      "max"           = 16
      "supports_zero" = true
    }

    proxy_secret_arn = "arn:aws:secretsmanager:us-west-2:111122223333:secret:worker-abc123"
  }

  expect_failures = [aws_db_subnet_group.this]
}
