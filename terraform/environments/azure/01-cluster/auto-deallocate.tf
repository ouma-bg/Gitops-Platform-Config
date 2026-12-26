# No Automation account, paid schedule or stored credentials required.
# Assign this custom role only to the VM itself, at its own VM scope.
resource "azurerm_role_definition" "self_deallocate" {
  name              = "${var.cluster_name}-self-deallocate"
  scope             = azurerm_resource_group.this.id
  assignable_scopes = [azurerm_resource_group.this.id]
  description       = "Academic four-hour safeguard: read/deallocate project VM only."
  permissions {
    actions = ["Microsoft.Compute/virtualMachines/read", "Microsoft.Compute/virtualMachines/deallocate/action"]
  }
}

resource "azurerm_role_assignment" "self_deallocate" {
  count                            = var.node_count
  scope                            = azurerm_linux_virtual_machine.node[count.index].id
  role_definition_id               = azurerm_role_definition.self_deallocate.role_definition_resource_id
  principal_id                     = azurerm_linux_virtual_machine.node[count.index].identity[0].principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}
