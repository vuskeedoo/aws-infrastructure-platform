locals {
  pg      = var.engine == "postgres"
  restore = var.snapshot_id != null || var.restore_source != null
  logs    = local.pg ? ["postgresql", "upgrade"] : ["error", "slowquery"]
}

resource "aws_db_instance" "this" {
  count = var.topology == "cluster" ? 0 : 1

  identifier                      = var.name
  engine                          = var.engine
  engine_version                  = var.engine_version
  username                        = local.restore ? null : "dbadmin"
  instance_class                  = var.instance_class
  storage_type                    = "gp3"
  allocated_storage               = var.storage_gib
  max_allocated_storage           = var.max_storage_gib
  publicly_accessible             = false
  multi_az                        = var.topology == "standby"
  snapshot_identifier             = var.snapshot_id
  parameter_group_name            = var.parameter_group
  enabled_cloudwatch_logs_exports = local.logs
  maintenance_window              = var.maintenance_window
  backup_window                   = "03:00-04:00"

  dynamic "restore_to_point_in_time" {
    for_each = var.restore_source == null ? [] : [var.restore_source]

    content {
      source_db_instance_identifier = restore_to_point_in_time.value
      use_latest_restorable_time    = true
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
  monitoring_interval                 = var.monitoring_role_arn == null ? 0 : 60
  monitoring_role_arn                 = var.monitoring_role_arn
  performance_insights_enabled        = true
  tags                                = var.tags

  lifecycle {
    precondition {
      condition = (
        contains(["single", "standby"], var.topology) &&
        contains(["postgres", "mysql"], var.engine) &&
        var.retention >= 1 &&
        var.retention <= 35 &&
        !(var.restore_source != null && var.snapshot_id != null)
      )
      error_message = "Check engine, backup retention and mutually exclusive restore paths."
    }
  }
}

resource "aws_rds_cluster" "this" {
  count = var.topology == "cluster" ? 1 : 0

  engine                          = var.engine
  db_cluster_instance_class       = var.instance_class
  storage_type                    = "gp3"
  allocated_storage               = var.storage_gib
  enabled_cloudwatch_logs_exports = local.logs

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
  monitoring_interval                 = var.monitoring_role_arn == null ? 0 : 60
  monitoring_role_arn                 = var.monitoring_role_arn
  performance_insights_enabled        = true
  tags                                = var.tags

  lifecycle {
    precondition {
      condition = (
        var.backup_region == null &&
        contains(["postgres", "mysql"], var.engine) &&
        var.retention >= 1 &&
        var.retention <= 35 &&
        !(var.restore_source != null && var.snapshot_id != null)
      )
      error_message = "Check engine, backup retention and mutually exclusive restore paths."
    }
  }
}

resource "aws_db_instance_automated_backups_replication" "replica" {
  count = var.backup_region == null || var.topology == "cluster" ? 0 : 1

  region                 = var.backup_region
  source_db_instance_arn = aws_db_instance.this[0].arn
  retention_period       = var.retention
}
