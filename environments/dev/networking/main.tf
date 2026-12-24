terraform {
  backend "s3" {
    use_lockfile = true
    encrypt      = true
  }
}

variable "account_id" {
  type        = string
  description = "Approved target account, supplied by the protected environment"
}

variable "flow_log_bucket_arn" {
  type        = string
  description = "Authorized central logging destination ARN"
}

locals {
  cfg  = yamldecode(file("${path.module}/../settings.yaml"))
  name = local.cfg.name
}

provider "aws" {
  region              = local.cfg.region
  allowed_account_ids = [var.account_id]

  default_tags {
    tags = module.labels.default_tags
  }
}

module "labels" {
  source = "../../../modules/tags"

  context = local.cfg.tags
}

module "network" {
  source = "../../../modules/vpc"

  name                = local.name
  zones               = local.cfg.zones
  cidr                = local.cfg.cidr
  nat_mode            = local.cfg.nat
  flow_log_bucket_arn = var.flow_log_bucket_arn
  tags                = module.labels.default_tags
}

resource "aws_ssm_parameter" "network" {
  name = "/${local.name}/network"
  type = "String"

  value = jsonencode({
    vpc = module.network.vpc_id
    app = module.network.app_subnets
    db  = module.network.db_subnets
  })
}
