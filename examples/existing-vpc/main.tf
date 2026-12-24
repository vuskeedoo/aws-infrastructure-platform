variable "subnets" {
  type = list(string)
}

variable "admin" {
  type = string
}

provider "aws" {
  region = "us-west-2"
}

module "eks" {
  source = "../../modules/eks"

  name           = "company-platform-dev"
  subnet_ids     = var.subnets
  admin_role_arn = var.admin
}

output "endpoint" {
  value = module.eks.endpoint
}
