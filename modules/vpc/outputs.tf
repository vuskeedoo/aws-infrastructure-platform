output "vpc_id" {

  description = "Vpc id"
  value       = aws_vpc.this.id
}

output "edge_subnets" {

  description = "Edge subnets"
  value       = [for z in var.zones : aws_subnet.tier["edge-${z}"].id]
}

output "app_subnets" {

  description = "App subnets"
  value       = [for z in var.zones : aws_subnet.tier["app-${z}"].id]
}

output "db_subnets" {

  description = "Db subnets"
  value       = [for z in var.zones : aws_subnet.tier["db-${z}"].id]
}
