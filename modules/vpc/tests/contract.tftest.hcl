mock_provider "aws" {}

run "isolated" {
  command = plan

  variables {
    name  = "demo"
    zones = ["us-west-2a", "us-west-2b"]
  }

  assert {
    condition     = length(aws_subnet.tier) == 6 && length(aws_nat_gateway.this) == 2
    error_message = "Check available zones"
  }

  assert {
    condition     = alltrue([for s in aws_subnet.tier : !s.map_public_ip_on_launch])
    error_message = "No automatic public IPs"
  }
}

run "low_cost" {
  command = plan

  variables {
    name     = "demo"
    zones    = ["us-west-2a", "us-west-2b"]
    nat_mode = "single"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1
    error_message = "Expected shared NAT"
  }
}
