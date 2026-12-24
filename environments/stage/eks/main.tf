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

variable "admin_arn" {
  type        = string
  description = "Pre-existing administrator role"
}

variable "sns_key" {
  type        = string
  description = "Customer-managed SNS key permitting alarm publishing"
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

module "cluster" {
  source = "../../../modules/eks"

  name           = local.name
  subnet_ids     = local.network.app
  admin_role_arn = var.admin_arn
  node_groups    = local.cfg.managed_node_groups
  tags           = module.labels.default_tags
}

module "observability" {
  source = "../../../modules/observability"

  cluster     = module.cluster.cluster_name
  retention   = local.cfg.log_retention
  sns_key_arn = var.sns_key
  tags        = module.labels.default_tags

  depends_on = [module.cluster]
}

resource "aws_ssm_parameter" "cluster" {
  name = "/${local.name}/cluster"
  type = "String"

  value = jsonencode({
    sg    = module.cluster.cluster_security_group_id
    topic = module.observability.topic_arn
  })
}

resource "aws_sqs_queue" "dead" {
  name                      = "${local.name}-dead"
  sqs_managed_sse_enabled   = true
  message_retention_seconds = 1209600
}

resource "aws_sqs_queue" "work" {
  name                       = "${local.name}-work"
  sqs_managed_sse_enabled    = true
  visibility_timeout_seconds = 180
  redrive_policy             = jsonencode({ deadLetterTargetArn = aws_sqs_queue.dead.arn, maxReceiveCount = 4 })
}

resource "aws_iam_role" "consumer" {
  name = "${local.name}-consumer"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
      Condition = {
        StringEquals = {
          "aws:RequestTag/kubernetes-namespace"       = "platform"
          "aws:RequestTag/kubernetes-service-account" = "worker"
          "aws:RequestTag/eks-cluster-name"           = local.name
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "consumer" {
  role = aws_iam_role.consumer.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Resource = aws_sqs_queue.work.arn
      Action = [
        "sqs:ReceiveMessage",
        "sqs:DeleteMessage",
        "sqs:GetQueueAttributes",
        "sqs:ChangeMessageVisibility"
      ]
    }]
  })
}

resource "aws_eks_pod_identity_association" "worker" {
  cluster_name    = module.cluster.cluster_name
  namespace       = "platform"
  service_account = "worker"
  role_arn        = aws_iam_role.consumer.arn
}

resource "aws_iam_role" "scaler" {
  name = "${local.name}-scaler"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
      Condition = {
        StringEquals = {
          "aws:RequestTag/kubernetes-namespace"       = "keda"
          "aws:RequestTag/kubernetes-service-account" = "keda-operator"
          "aws:RequestTag/eks-cluster-name"           = local.name
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "scaler" {
  role = aws_iam_role.scaler.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Resource = aws_sqs_queue.work.arn
      Action   = ["sqs:GetQueueAttributes"]
    }]
  })
}

resource "aws_eks_pod_identity_association" "scaler" {
  cluster_name    = module.cluster.cluster_name
  namespace       = "keda"
  service_account = "keda-operator"
  role_arn        = aws_iam_role.scaler.arn
}
