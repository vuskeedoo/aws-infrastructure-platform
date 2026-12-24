locals {
  aurora  = var.deployment_type == "aurora"
  cluster = local.aurora || var.topology == "cluster"
  prod    = var.environment == "prod"
  port    = var.engine == "mysql" ? 3306 : 5432
  param   = var.engine == "mysql" ? "require_secure_transport" : "rds.force_ssl"
  value   = var.engine == "mysql" ? "ON" : "1"
}
resource "aws_db_subnet_group" "this" {
  name       = var.name
  subnet_ids = var.subnet_ids
  tags       = var.tags
  lifecycle {
    precondition {
      condition     = contains(["dev", "stage", "prod"], var.environment) && contains(["aurora", "rds"], var.deployment_type) && length(var.subnet_ids) == length(var.zones) && length(distinct(var.zones)) >= (!local.aurora && local.cluster ? 3 : 2)
      error_message = "Use two zones, or three zones for an RDS Multi-AZ DB cluster."
    }
    precondition {
      condition     = (!local.prod || (local.aurora ? var.instance_count >= 2 : var.topology != "single")) && (var.serverless == null ? true : local.aurora && (var.serverless.min > 0 || (!local.prod && var.proxy_secret_arn == null)))
      error_message = "Keep prod highly available. Auto-pause requires a non-prod Aurora database without a proxy."
    }
  }
}
resource "aws_security_group" "db" {
  name_prefix = "${var.name}-db-"
  description = "Database access from named clients"
  vpc_id      = var.vpc_id
  tags        = var.tags
}
resource "aws_vpc_security_group_ingress_rule" "client" {
  for_each                     = { for k, id in var.client_security_groups : tostring(k) => id }
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = each.value
  from_port                    = local.port
  to_port                      = local.port
  ip_protocol                  = "tcp"
  description                  = "Application TLS client"
}
resource "aws_vpc_security_group_ingress_rule" "proxy" {
  count                        = var.proxy_secret_arn == null ? 0 : 1
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.db.id
  from_port                    = local.port
  to_port                      = local.port
  ip_protocol                  = "tcp"
  description                  = "Proxy to DB"
}
resource "aws_vpc_security_group_egress_rule" "proxy" {
  count                        = var.proxy_secret_arn == null ? 0 : 1
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.db.id
  from_port                    = local.port
  to_port                      = local.port
  ip_protocol                  = "tcp"
  description                  = "Proxy connections to DB"
}
resource "aws_db_parameter_group" "tls" {
  count       = local.cluster ? 0 : 1
  name_prefix = "${var.name}-"
  family      = var.family
  parameter {
    name         = local.param
    value        = local.value
    apply_method = "pending-reboot"
  }
  lifecycle { create_before_destroy = true }
  tags = var.tags
}
resource "aws_rds_cluster_parameter_group" "tls" {
  count       = local.cluster ? 1 : 0
  name_prefix = "${var.name}-"
  family      = var.family
  parameter {
    name         = local.param
    value        = local.value
    apply_method = "pending-reboot"
  }
  lifecycle { create_before_destroy = true }
  tags = var.tags
}
module "rds" {
  count    = local.aurora ? 0 : 1
  source   = "../rds"
  topology = var.topology

  name                = var.name
  engine              = var.engine
  engine_version      = var.engine_version
  subnet_group        = aws_db_subnet_group.this.name
  instance_class      = var.instance_class
  security_groups     = [aws_security_group.db.id]
  kms_key_arn         = var.kms_key_arn
  retention           = local.prod ? 35 : 7
  protect             = local.prod
  monitoring_role_arn = var.monitoring_role_arn
  parameter_group     = local.cluster ? aws_rds_cluster_parameter_group.tls[0].name : aws_db_parameter_group.tls[0].name
  tags                = var.tags

}
module "aurora" {
  count          = local.aurora ? 1 : 0
  source         = "../aurora"
  instance_count = var.instance_count
  serverless     = var.serverless
  zones          = var.zones

  name                = var.name
  engine              = var.engine
  engine_version      = var.engine_version
  subnet_group        = aws_db_subnet_group.this.name
  instance_class      = var.instance_class
  security_groups     = [aws_security_group.db.id]
  kms_key_arn         = var.kms_key_arn
  retention           = local.prod ? 35 : 7
  protect             = local.prod
  monitoring_role_arn = var.monitoring_role_arn
  parameter_group     = local.cluster ? aws_rds_cluster_parameter_group.tls[0].name : aws_db_parameter_group.tls[0].name
  tags                = var.tags

}
module "proxy" {
  count           = var.proxy_secret_arn == null ? 0 : 1
  source          = "../rds-proxy"
  name            = var.name
  engine          = var.engine
  cluster         = local.cluster
  subnet_ids      = var.subnet_ids
  security_groups = [aws_security_group.db.id]
  secret_arn      = var.proxy_secret_arn
  key_arn         = var.kms_key_arn
  tags            = var.tags
  depends_on      = [module.rds, module.aurora]
}
