resource "aws_iam_role" "control" {
  name = "${var.name}-control"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "eks.amazonaws.com" }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role" "nodes" {
  name = "${var.name}-nodes"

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

resource "aws_iam_role_policy_attachment" "control" {
  role       = aws_iam_role.control.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role_policy_attachment" "nodes" {
  for_each = toset(["AmazonEKSWorkerNodePolicy", "AmazonEC2ContainerRegistryPullOnly"])

  role       = aws_iam_role.nodes.name
  policy_arn = "arn:aws:iam::aws:policy/${each.key}"
}

resource "aws_iam_role" "cni" {
  name = "${var.name}-vpc-cni"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = ["sts:AssumeRole", "sts:TagSession"]
      Principal = { Service = "pods.eks.amazonaws.com" }
      Condition = {
        StringEquals = {
          "aws:RequestTag/kubernetes-namespace"       = "kube-system"
          "aws:RequestTag/kubernetes-service-account" = "aws-node"
          "aws:RequestTag/eks-cluster-name"           = var.name
        }
      }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "cni" {
  role       = aws_iam_role.cni.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_cloudwatch_log_group" "control" {
  name              = "/aws/eks/${var.name}/cluster"
  retention_in_days = 30
  kms_key_id        = var.kms_key_arn
  tags              = var.tags
}

resource "aws_eks_cluster" "this" {
  name                      = var.name
  role_arn                  = aws_iam_role.control.arn
  version                   = var.kubernetes_version
  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }

  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = length(var.public_cidrs) > 0
    public_access_cidrs     = length(var.public_cidrs) > 0 ? var.public_cidrs : null
  }

  encryption_config {
    resources = ["secrets"]

    provider {
      key_arn = var.kms_key_arn == null ? aws_kms_key.secrets[0].arn : var.kms_key_arn
    }
  }

  lifecycle {
    precondition {
      condition = (
        length(var.subnet_ids) >= 2 &&
        alltrue([
          for c in var.public_cidrs :
          can(cidrnetmask(c)) && try(tonumber(split("/", c)[1]) >= 16, false)
        ]) &&
        can(regex("^arn:aws:iam::[0-9]{12}:role/[^*]+$", var.admin_role_arn))
      )
      error_message = "Supply private subnets, a named admin role and tightly scoped CIDRs."
    }

    precondition {
      condition = try(
        var.node_groups["system"].min_size >= 1 &&
        var.node_groups["system"].capacity_type == "ON_DEMAND" &&
        var.node_groups["system"].labels.workload == "system",
        false
      )
      error_message = "Reserve an always-on system group."
    }
  }

  depends_on = [aws_iam_role_policy_attachment.control, aws_cloudwatch_log_group.control]
  tags       = var.tags
}

resource "aws_eks_access_entry" "admin" {
  cluster_name  = aws_eks_cluster.this.name
  principal_arn = var.admin_role_arn
  tags          = var.tags
}

resource "aws_eks_access_policy_association" "admin" {
  cluster_name  = aws_eks_cluster.this.name
  principal_arn = aws_eks_access_entry.admin.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

resource "aws_eks_access_entry" "member" {
  for_each = var.access

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = each.value.role_arn
  tags          = var.tags
}

resource "aws_eks_access_policy_association" "member" {
  for_each = var.access

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = aws_eks_access_entry.member[each.key].principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/${each.value.edit ? "AmazonEKSEditPolicy" : "AmazonEKSViewPolicy"}"

  access_scope {
    type       = "namespace"
    namespaces = each.value.namespaces
  }
}

resource "aws_eks_pod_identity_association" "binding" {
  for_each = merge(
    var.pod_roles,
    {
      "vpc-cni" = {
        namespace       = "kube-system"
        service_account = "aws-node"
        role_arn        = aws_iam_role.cni.arn
      }
    }
  )

  cluster_name    = aws_eks_cluster.this.name
  namespace       = each.value.namespace
  service_account = each.value.service_account
  role_arn        = each.value.role_arn
  tags            = var.tags
}

resource "aws_eks_addon" "bootstrap" {
  for_each = {
    for k, v in var.addons :
    k => v
    if contains(["vpc-cni", "eks-pod-identity-agent", "kube-proxy"], k)
  }

  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = each.key
  addon_version               = each.value
  configuration_values        = each.key == "vpc-cni" ? jsonencode({ enableNetworkPolicy = "true" }) : null
  resolve_conflicts_on_create = "OVERWRITE"
  tags                        = var.tags

  depends_on = [aws_eks_pod_identity_association.binding, aws_iam_role_policy_attachment.cni]
}

module "group" {
  for_each = var.node_groups

  source = "../node-group"

  name        = each.key
  cluster     = aws_eks_cluster.this.name
  role_arn    = aws_iam_role.nodes.arn
  subnet_ids  = var.subnet_ids
  settings    = each.value
  kms_key_arn = var.kms_key_arn
  tags        = var.tags

  depends_on = [aws_iam_role_policy_attachment.nodes, aws_eks_addon.bootstrap]
}

resource "aws_eks_addon" "service" {
  for_each = {
    for k, v in var.addons :
    k => v
    if !contains(["vpc-cni", "eks-pod-identity-agent", "kube-proxy"], k)
  }

  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = each.key
  addon_version               = each.value
  resolve_conflicts_on_create = "OVERWRITE"

  depends_on = [module.group]
  tags       = var.tags
}

resource "aws_kms_key" "secrets" {
  count = var.kms_key_arn == null ? 1 : 0

  description             = "${var.name} EKS secret encryption"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  tags                    = var.tags
}
