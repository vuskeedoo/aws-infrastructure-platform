locals {
  pg      = var.engine == "postgres"
  restore = var.snapshot_id != null || var.restore_source != null
}

resource "aws_rds_cluster" "this" {
  engine                          = local.pg ? "aurora-postgresql" : "aurora-mysql"
  engine_mode                     = "provisioned"
  enabled_cloudwatch_logs_exports = local.pg ? ["postgresql"] : ["error", "slowquery"]

  dynamic "serverlessv2_scaling_configuration" {
    for_each = var.serverless == null ? [] : [var.serverless]

    content {
      min_capacity             = var.serverless.min
      max_capacity             = var.serverless.max
      seconds_until_auto_pause = var.serverless.min == 0 ? var.serverless.idle_seconds : null
    }
  }

  cluster_identifier              = var.name
  engine_version                  = var.engine_version
  master_username                 = local.restore ? null : "dbadmin"
  db_cluster_parameter_group_name = var.parameter_group
  snapshot_identifier             = var.snapshot_id
  preferred_maintenance_window    = var.maintenance_window
  preferred_backup_window         = "03:00-04:00"

  dynamic "restore_to_point_in_time" {
    for_each = var.restore_source == null ? [] : [var.restore_source]

    content {
      source_cluster_identifier  = restore_to_point_in_time.value
      use_latest_restorable_time = true
    }
  }

  storage_encrypted                   = true
  kms_key_id                          = var.kms_key_arn
  db_subnet_group_name                = var.subnet_group
  vpc_security_group_ids              = var.security_groups
  iam_database_authentication_enabled = true
  manage_master_user_password         = true
  master_user_secret_kms_key_id       = var.kms_key_arn
  backup_retention_period             = var.retention
  copy_tags_to_snapshot               = true
  deletion_protection                 = var.protect
  skip_final_snapshot                 = !var.protect
  final_snapshot_identifier           = var.protect ? "${var.name}-final" : null
  apply_immediately                   = false

  tags = var.tags

  lifecycle {
    precondition {
      condition = (
        var.instance_count >= 1 &&
        (var.serverless == null ? true : (
          var.serverless.min <= var.serverless.max &&
          var.serverless.max >= 1 &&
          var.serverless.max <= 256 &&
          var.serverless.min >= 0 &&
          floor(var.serverless.min * 2) == var.serverless.min * 2 &&
          floor(var.serverless.max * 2) == var.serverless.max * 2 &&
          (
            var.serverless.min > 0 || (
              var.serverless.supports_zero &&
              var.engine_version != null &&
              var.serverless.idle_seconds >= 300 &&
              var.serverless.idle_seconds <= 86400
            )
          )
        )) &&
        contains(["postgres", "mysql"], var.engine) &&
        var.retention >= 1 &&
        var.retention <= 35 &&
        !(var.restore_source != null && var.snapshot_id != null)
      )
      error_message = "Check ACUs, auto-pause support, instance count, engine, backup retention and mutually exclusive restore paths."
    }
  }
}

resource "aws_rds_cluster_instance" "member" {
  count = var.instance_count

  identifier                   = "${var.name}-${count.index + 1}"
  cluster_identifier           = aws_rds_cluster.this.id
  engine                       = aws_rds_cluster.this.engine
  engine_version               = var.engine_version
  instance_class               = var.serverless == null ? var.instance_class : "db.serverless"
  db_subnet_group_name         = var.subnet_group
  availability_zone            = length(var.zones) > 0 ? element(var.zones, count.index) : null
  publicly_accessible          = false
  performance_insights_enabled = true
  monitoring_interval          = var.monitoring_role_arn == null ? 0 : 60
  monitoring_role_arn          = var.monitoring_role_arn
  tags                         = var.tags
}
