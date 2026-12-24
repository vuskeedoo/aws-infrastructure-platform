output "cluster_name" {

  description = "Cluster name"
  value       = aws_eks_cluster.this.name
}

output "endpoint" {

  description = "Endpoint"
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_security_group_id" {

  description = "Cluster security group id"
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "node_role_arn" {

  description = "Node role arn"
  value       = aws_iam_role.nodes.arn
}

output "node_role_name" {

  description = "Node role name"
  value       = aws_iam_role.nodes.name
}

output "group_names" {

  description = "Group names"
  value       = keys(module.group)
}
