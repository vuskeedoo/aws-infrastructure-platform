output "endpoint" {
  description = "Endpoint"

  value = (
    var.proxy_secret_arn != null ? module.proxy[0].endpoint : local.aurora
    ? module.aurora[0].endpoint
    : module.rds[0].endpoint
  )
}

output "resource_id" {
  description = "Resource id"
  value       = local.aurora ? module.aurora[0].resource_id : module.rds[0].resource_id
}

output "secret_arn" {
  description = "Secret arn"
  value       = local.aurora ? module.aurora[0].secret_arn : module.rds[0].secret_arn
}
