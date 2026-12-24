mock_provider "aws" {}

run "reader" {
  command = plan

  variables {
    name            = "example"
    subnet_group    = "private"
    security_groups = ["sg-12345678"]
  }

  assert {
    condition     = length(aws_rds_cluster_instance.member) == 2 && aws_rds_cluster.this.deletion_protection
    error_message = "Missing protection"
  }
}

run "serverless" {
  command = plan

  variables {
    name            = "example"
    subnet_group    = "private"
    security_groups = ["sg-12345678"]
    engine_version  = "16.6"

    serverless = {
      "min"           = 0
      "max"           = 8
      "supports_zero" = true
    }
  }

  assert {
    condition     = aws_rds_cluster_instance.member[0].instance_class == "db.serverless"
    error_message = "Incorrect instance class"
  }
}

run "inverted" {
  command = plan

  variables {
    name            = "example"
    subnet_group    = "private"
    security_groups = ["sg-12345678"]
    serverless      = { "min" = 4, "max" = 2 }
  }

  expect_failures = [aws_rds_cluster.this]
}
