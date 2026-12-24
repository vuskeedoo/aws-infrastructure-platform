data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  events = {
    Health    = "AWS Health Event"
    Spot      = "EC2 Spot Instance Interruption Warning"
    Rebalance = "EC2 Instance Rebalance Recommendation"
    Instance  = "EC2 Instance State-change Notification"
    Capacity  = "EC2 Capacity Reservation Instance Interruption Warning"
  }
}

resource "aws_sqs_queue" "notice" {
  name                      = "${var.cluster}-interruptions"
  message_retention_seconds = 300
  sqs_managed_sse_enabled   = true
  tags                      = var.tags
}

resource "aws_cloudwatch_event_rule" "notice" {
  for_each = local.events

  name = "${var.cluster}-${each.key}"

  event_pattern = jsonencode({
    source        = [each.key == "Health" ? "aws.health" : "aws.ec2"]
    "detail-type" = [each.value]
  })

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "queue" {
  for_each = local.events

  rule = aws_cloudwatch_event_rule.notice[each.key].name
  arn  = aws_sqs_queue.notice.arn
}

resource "aws_sqs_queue_policy" "notice" {
  queue_url = aws_sqs_queue.notice.url

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "events.amazonaws.com" }
        Action    = "sqs:SendMessage"
        Resource  = aws_sqs_queue.notice.arn
        Condition = {
          ArnEquals = {
            "aws:SourceArn" = [for r in aws_cloudwatch_event_rule.notice : r.arn]
          }
        }
      },
      {
        Effect    = "Deny"
        Principal = "*"
        Action    = "sqs:*"
        Resource  = aws_sqs_queue.notice.arn
        Condition = { Bool = { "aws:SecureTransport" = "false" } }
      }
    ]
  })
}

resource "aws_iam_role" "node" {
  name = "KarpenterNodeRole-${var.cluster}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "node" {
  for_each = toset(["AmazonEKSWorkerNodePolicy", "AmazonEC2ContainerRegistryPullOnly"])

  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/${each.key}"
}

resource "aws_eks_access_entry" "worker" {
  cluster_name  = var.cluster
  principal_arn = aws_iam_role.node.arn
  type          = "EC2_LINUX"
  tags          = var.tags
}

resource "aws_iam_role" "controller" {
  name = "${var.cluster}-karpenter"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = ["sts:AssumeRole", "sts:TagSession"]
      Principal = { Service = "pods.eks.amazonaws.com" }
      Condition = {
        StringEquals = {
          "aws:RequestTag/kubernetes-namespace"       = "kube-system"
          "aws:RequestTag/kubernetes-service-account" = "karpenter"
          "aws:RequestTag/eks-cluster-name"           = var.cluster
        }
      }
    }]
  })

  tags = var.tags
}

resource "aws_iam_policy" "controller" {
  for_each = fileset("${path.module}/iam", "*.json.tftpl")

  name = "${var.cluster}-${trimsuffix(each.key, ".json.tftpl")}"

  policy = templatefile("${path.module}/iam/${each.key}", {
    region    = data.aws_region.current.region
    partition = data.aws_partition.current.partition
    account   = data.aws_caller_identity.current.account_id
    cluster   = var.cluster
    role      = aws_iam_role.node.arn
    queue     = aws_sqs_queue.notice.arn
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "controller" {
  for_each = aws_iam_policy.controller

  role       = aws_iam_role.controller.name
  policy_arn = each.value.arn
}

resource "aws_eks_pod_identity_association" "controller" {
  cluster_name    = var.cluster
  namespace       = "kube-system"
  service_account = "karpenter"
  role_arn        = aws_iam_role.controller.arn
  tags            = var.tags
}

resource "helm_release" "crds" {
  name      = "karpenter-crd"
  namespace = "kube-system"
  chart     = "oci://public.ecr.aws/karpenter/karpenter-crd"
  version   = var.chart_version
}

resource "helm_release" "controller" {
  name      = "karpenter"
  namespace = "kube-system"
  chart     = "oci://public.ecr.aws/karpenter/karpenter"
  version   = var.chart_version
  skip_crds = true
  atomic    = true

  values = [yamlencode({
    nodeSelector = { workload = "system" }
    replicas     = 2
    settings = {
      clusterName       = var.cluster
      interruptionQueue = aws_sqs_queue.notice.name
    }
    controller = {
      resources = {
        requests = { cpu = "500m", memory = "1Gi" }
        limits   = { memory = "1Gi" }
      }
    }
  })]

  depends_on = [
    helm_release.crds,
    aws_iam_role_policy_attachment.controller,
    aws_eks_pod_identity_association.controller,
    aws_eks_access_entry.worker,
    aws_sqs_queue_policy.notice
  ]
}
