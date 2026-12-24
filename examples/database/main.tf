variable "vpc" {
  type = string
}

variable "subnets" {
  type = list(string)
}

provider "aws" {
  region = "us-west-2"
}

module "orders" {
  source = "../../modules/database"

  name            = "orders"
  environment     = "prod"
  deployment_type = "aurora"
  family          = "aurora-postgresql16"
  engine_version  = "16.8"
  vpc_id          = var.vpc
  subnet_ids      = var.subnets
  zones           = ["us-west-2a", "us-west-2b"]
}

output "endpoint" {
  value = module.orders.endpoint
}
