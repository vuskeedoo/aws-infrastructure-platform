resource "aws_launch_template" "node" {
  name_prefix            = "${var.cluster}-${var.name}-"
  update_default_version = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_type           = "gp3"
      volume_size           = var.settings.disk_size
      encrypted             = "true"
      kms_key_id            = var.kms_key_arn
      delete_on_termination = "true"
    }
  }

  dynamic "tag_specifications" {
    for_each = toset(["instance", "volume"])

    content {
      resource_type = tag_specifications.value
      tags          = merge(var.tags, { Name = "${var.cluster}-${var.name}" })
    }
  }

  tags = var.tags

  lifecycle {
    create_before_destroy = true

    precondition {
      condition = (
        var.settings.min_size >= 0 &&
        var.settings.max_size >= 1 &&
        var.settings.min_size <= var.settings.desired_size &&
        var.settings.desired_size <= var.settings.max_size &&
        length(var.settings.instance_types) > 0 &&
        alltrue([
          for s in values(var.settings.schedules) :
          s.desired >= var.settings.min_size && s.desired <= var.settings.max_size
        ]) &&
        !(var.settings.external_scaler && length(var.settings.schedules) > 0)
      )
      error_message = "Capacity must stay within bounds and have a single owner."
    }
  }
}

locals {
  external = var.settings.external_scaler || length(var.settings.schedules) > 0
  group    = one(concat(aws_eks_node_group.fixed[*], aws_eks_node_group.dynamic_size[*]))
}

resource "aws_eks_node_group" "dynamic_size" {
  count = local.external ? 1 : 0

  cluster_name    = var.cluster
  node_group_name = var.name
  node_role_arn   = var.role_arn
  subnet_ids      = var.subnet_ids
  instance_types  = var.settings.instance_types
  capacity_type   = var.settings.capacity_type
  ami_type        = var.settings.ami_type
  labels          = var.settings.labels

  dynamic "taint" {
    for_each = var.settings.taints

    content {
      key    = taint.value.key
      value  = taint.value.value
      effect = taint.value.effect
    }
  }

  launch_template {
    id      = aws_launch_template.node.id
    version = tostring(aws_launch_template.node.latest_version)
  }

  scaling_config {
    desired_size = var.settings.desired_size
    min_size     = var.settings.min_size
    max_size     = var.settings.max_size
  }

  update_config {
    max_unavailable = var.settings.max_unavailable
  }

  tags = var.tags

  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}

resource "aws_eks_node_group" "fixed" {
  count = local.external ? 0 : 1

  cluster_name    = var.cluster
  node_group_name = var.name
  node_role_arn   = var.role_arn
  subnet_ids      = var.subnet_ids
  instance_types  = var.settings.instance_types
  capacity_type   = var.settings.capacity_type
  ami_type        = var.settings.ami_type
  labels          = var.settings.labels

  dynamic "taint" {
    for_each = var.settings.taints

    content {
      key    = taint.value.key
      value  = taint.value.value
      effect = taint.value.effect
    }
  }

  launch_template {
    id      = aws_launch_template.node.id
    version = tostring(aws_launch_template.node.latest_version)
  }

  scaling_config {
    desired_size = var.settings.desired_size
    min_size     = var.settings.min_size
    max_size     = var.settings.max_size
  }

  update_config {
    max_unavailable = var.settings.max_unavailable
  }

  tags = var.tags
}

resource "aws_autoscaling_schedule" "window" {
  for_each = var.settings.schedules

  scheduled_action_name  = "${var.cluster}-${var.name}-${each.key}"
  autoscaling_group_name = local.group.resources[0].autoscaling_groups[0].name
  recurrence             = each.value.cron
  time_zone              = each.value.timezone
  desired_capacity       = each.value.desired
  min_size               = -1
  max_size               = -1
}
