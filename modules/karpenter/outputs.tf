output "worker_role" {

  description = "Worker role"
  value       = aws_iam_role.node.name
}

output "interruption_queue" {

  description = "Interruption queue"
  value       = aws_sqs_queue.notice.name
}
