output "endpoint" {

  description = "Endpoint"
  value       = aws_rds_cluster.this.endpoint
}

output "reader_endpoint" {

  description = "Reader endpoint"
  value       = aws_rds_cluster.this.reader_endpoint
}

output "resource_id" {

  description = "Resource id"
  value       = aws_rds_cluster.this.cluster_resource_id
}

output "secret_arn" {

  description = "Secret arn"
  value       = aws_rds_cluster.this.master_user_secret[0].secret_arn
}
