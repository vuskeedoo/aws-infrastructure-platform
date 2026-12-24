output "endpoint" {
  description = "Endpoint"
  value       = var.topology == "cluster" ? aws_rds_cluster.this[0].endpoint : aws_db_instance.this[0].address
}

output "identifier" {
  description = "Identifier"
  value       = var.name
}

output "secret_arn" {
  description = "Secret arn"

  value = (
    var.topology == "cluster"
    ? aws_rds_cluster.this[0].master_user_secret[0].secret_arn
    : aws_db_instance.this[0].master_user_secret[0].secret_arn
  )
}

output "resource_id" {
  description = "Resource id"

  value = (
    var.topology == "cluster"
    ? aws_rds_cluster.this[0].cluster_resource_id
    : aws_db_instance.this[0].resource_id
  )
}
