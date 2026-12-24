output "cost_allocation_tags" {
  description = "Cost allocation tags"
  value       = local.policy.cost_allocation_tags
}

output "default_tags" {
  description = "Default tags"
  value       = local.result
}
