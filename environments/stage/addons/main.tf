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

data "aws_eks_cluster" "this" {
  name = local.name
}

provider "helm" {
  kubernetes = {
    host                   = data.aws_eks_cluster.this.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--region", local.cfg.region, "--cluster-name", local.name]
    }
  }
}

module "karpenter" {
  source = "../../../modules/karpenter"

  cluster       = local.name
  chart_version = local.cfg.karpenter.chart
  tags          = module.labels.default_tags
}

locals {
  releases = yamldecode(file("${path.module}/../../../config/charts.yaml"))
}

resource "helm_release" "addons" {
  for_each = {
    for k, v in local.releases :
    k => v
    if k != "monitoring" || local.cfg.extended_monitoring
  }

  name             = each.key
  repository       = each.value.repository
  chart            = each.value.chart
  version          = each.value.version
  namespace        = each.value.namespace
  create_namespace = true
  atomic           = true
  values           = [yamlencode(try(each.value.values, {}))]
}
