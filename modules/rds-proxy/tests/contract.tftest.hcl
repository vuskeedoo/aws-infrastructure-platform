mock_provider "aws" {}

run "proxy" {
  command = plan

  variables {
    name            = "example"
    security_groups = ["sg-12345678"]
    subnet_ids      = ["subnet-12345678", "subnet-87654321"]
    secret_arn      = "arn:aws:secretsmanager:us-west-2:111122223333:secret:app-123456"
  }

  assert {
    condition     = aws_db_proxy.this.require_tls
    error_message = "TLS required"
  }
}
