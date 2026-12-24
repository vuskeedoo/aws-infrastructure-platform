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

data "aws_ssm_parameter" "network" {
  name = "/${local.name}/network"
}

locals {
  network = jsondecode(nonsensitive(data.aws_ssm_parameter.network.value))
}

data "aws_ssm_parameter" "cluster" {
  name = "/${local.name}/cluster"
}

locals {
  cluster = jsondecode(nonsensitive(data.aws_ssm_parameter.cluster.value))
  db      = local.cfg.database
}

module "db" {
  source = "../../../modules/database"

  name                   = local.name
  vpc_id                 = local.network.vpc
  subnet_ids             = local.network.db
  client_security_groups = [local.cluster.sg]
  zones                  = local.cfg.zones
  environment            = local.cfg.environment
  deployment_type        = local.db.type
  topology               = local.db.topology
  family                 = local.db.family
  engine_version         = local.db.version
  instance_count         = local.db.count
  serverless             = local.db.serverless
  tags                   = module.labels.default_tags
}

module "alarms" {
  source = "../../../modules/database-monitoring"

  identifier = local.db.type == "aurora" ? "${local.name}-1" : local.name
  topic_arn  = local.cluster.topic
  tags       = module.labels.default_tags
}

output "endpoint" {
  value = module.db.endpoint
}
