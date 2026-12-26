output "kubeconfig_path" {
  value = pathexpand(var.kubeconfig_path)
}

output "kube_context" {
  value = var.cluster_name
}

output "server_instance_id" {
  value = aws_instance.server.id
}

output "node_instance_ids" {
  description = "Open a shell on a node: aws ssm start-session --target <id>"
  value       = concat([aws_instance.server.id], aws_instance.agent[*].id)
}

output "node_count" {
  value = 1 + var.agent_count
}
