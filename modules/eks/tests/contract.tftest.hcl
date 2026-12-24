mock_provider "aws" {}

run "private" {
  command = plan

  variables {
    name           = "demo"
    subnet_ids     = ["subnet-12345678", "subnet-87654321"]
    admin_role_arn = "arn:aws:iam::111122223333:role/platform-admin"
  }

  assert {
    condition     = !aws_eks_cluster.this.vpc_config[0].endpoint_public_access
    error_message = "Control plane exposed"
  }

  assert {
    condition     = length(aws_eks_cluster.this.enabled_cluster_log_types) == 5
    error_message = "Missing logs"
  }
}

run "open_rejected" {
  command = plan

  variables {
    name           = "demo"
    subnet_ids     = ["subnet-12345678", "subnet-87654321"]
    admin_role_arn = "arn:aws:iam::111122223333:role/platform-admin"
    public_cidrs   = ["0.0.0.0/0"]
  }

  expect_failures = [aws_eks_cluster.this]
}
