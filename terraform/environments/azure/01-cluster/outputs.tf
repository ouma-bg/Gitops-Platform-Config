output "resource_group" {
  value = azurerm_resource_group.this.name
}
output "node_names" {
  value = azurerm_linux_virtual_machine.node[*].name
}
output "server_public_ip" {
  value = azurerm_public_ip.node[0].ip_address
}
output "node_count" {
  value = var.node_count
}
output "kubeconfig_path" {
  value = pathexpand(var.kubeconfig_path)
}
output "kube_context" {
  value = var.cluster_name
}
