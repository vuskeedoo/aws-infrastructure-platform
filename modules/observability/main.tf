resource "aws_iam_role" "collector" {
  name = "${var.cluster}-cloudwatch"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
      Condition = {
        StringEquals = {
          "aws:RequestTag/kubernetes-namespace"       = "amazon-cloudwatch"
          "aws:RequestTag/kubernetes-service-account" = "cloudwatch-agent"
          "aws:RequestTag/eks-cluster-name"           = var.cluster
        }
      }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "collector" {
  role       = aws_iam_role.collector.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_cloudwatch_log_group" "containers" {
  for_each = toset(["application", "dataplane", "host", "performance"])

  name              = "/aws/containerinsights/${var.cluster}/${each.key}"
  retention_in_days = var.retention
  kms_key_id        = var.kms_key_arn
  tags              = var.tags
}

resource "aws_eks_addon" "insights" {
  cluster_name  = var.cluster
  addon_name    = "amazon-cloudwatch-observability"
  addon_version = var.addon_version

  configuration_values = jsonencode({
    containerLogs = { enabled = true }
    agent = {
      config = {
        logs = {
          metrics_collected = { kubernetes = { enhanced_container_insights = true } }
        }
        traces = { traces_collected = {} }
      }
    }
  })

  pod_identity_association {
    service_account = "cloudwatch-agent"
    role_arn        = aws_iam_role.collector.arn
  }

  depends_on = [aws_iam_role_policy_attachment.collector, aws_cloudwatch_log_group.containers]
  tags       = var.tags
}

resource "aws_sns_topic" "alerts" {
  name              = "${var.cluster}-operations"
  kms_master_key_id = var.sns_key_arn
  tags              = var.tags
}

resource "aws_cloudwatch_log_metric_filter" "events" {
  for_each = toset(["FailedScheduling", "BackOff", "Evicted", "OOMKilled"])

  name           = "${var.cluster}-${each.key}"
  pattern        = "\"${each.key}\""
  log_group_name = aws_cloudwatch_log_group.containers["application"].name

  metric_transformation {
    name          = each.key
    namespace     = "Platform/${var.cluster}"
    value         = "1"
    default_value = 0
  }
}

resource "aws_cloudwatch_metric_alarm" "cluster" {
  for_each = merge(var.thresholds, {
    FailedScheduling = 1
    BackOff          = 5
    Evicted          = 1
    OOMKilled        = 1
  })

  alarm_name          = "${var.cluster}-${each.key}"
  namespace           = contains(keys(var.thresholds), each.key) ? "ContainerInsights" : "Platform/${var.cluster}"
  metric_name         = each.key
  dimensions          = contains(keys(var.thresholds), each.key) ? { ClusterName = var.cluster } : {}
  comparison_operator = "GreaterThanOrEqualToThreshold"
  statistic           = contains(keys(var.thresholds), each.key) ? "Average" : "Sum"
  threshold           = each.value
  evaluation_periods  = contains(keys(var.thresholds), each.key) ? 2 : 1
  period              = 300
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
  tags                = var.tags
}
