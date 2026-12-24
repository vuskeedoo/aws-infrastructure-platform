mock_provider "aws" {}

run "secure" {
  command = plan

  variables {
    name            = "example"
    subnet_group    = "private"
    security_groups = ["sg-12345678"]
  }

  assert {
    condition = (
      !aws_db_instance.this[0].publicly_accessible &&
      aws_db_instance.this[0].storage_encrypted &&
      aws_db_instance.this[0].multi_az
    )
    error_message = "Check private standby defaults"
  }
}

run "cluster" {
  command = plan

  variables {
    name            = "example"
    subnet_group    = "private"
    security_groups = ["sg-12345678"]
    topology        = "cluster"
    engine          = "mysql"
    instance_class  = "db.m6gd.large"
  }

  assert {
    condition     = length(aws_db_instance.this) == 0 && length(aws_rds_cluster.this) == 1
    error_message = "Wrong architecture"
  }
}

run "backups_required" {
  command = plan

  variables {
    name            = "example"
    subnet_group    = "private"
    security_groups = ["sg-12345678"]
    retention       = 0
  }

  expect_failures = [aws_db_instance.this[0]]
}
