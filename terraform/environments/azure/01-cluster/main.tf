locals {
  tags = {
    Project     = "gitops-platform"
    Environment = "academic-azure"
    ManagedBy   = "terraform"
  }
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${var.cluster_name}"
  location = var.location
  tags     = local.tags
  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_virtual_network" "this" {
  name                = "vnet-${var.cluster_name}"
  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location
  address_space       = ["10.30.0.0/16"]
  tags                = local.tags
}

resource "azurerm_subnet" "nodes" {
  name                            = "nodes"
  resource_group_name             = azurerm_resource_group.this.name
  virtual_network_name            = azurerm_virtual_network.this.name
  address_prefixes                = ["10.30.1.0/24"]
  default_outbound_access_enabled = false
}

resource "azurerm_network_security_group" "nodes" {
  name                = "nsg-${var.cluster_name}"
  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location
  tags                = local.tags

  security_rule {
    name                       = "SSH-admin-only"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.admin_cidr
    destination_address_prefix = "*"
  }
  security_rule {
    name                       = "k3s-api-kubelet-internal"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["6443", "10250"]
    source_address_prefix      = "10.30.1.0/24"
    destination_address_prefix = "10.30.1.0/24"
  }
  security_rule {
    name                       = "flannel-internal"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Udp"
    source_port_range          = "*"
    destination_port_range     = "8472"
    source_address_prefix      = "10.30.1.0/24"
    destination_address_prefix = "10.30.1.0/24"
  }
  # Override Azure's default broad AllowVnetInBound rule.
  security_rule {
    name                       = "deny-other-inbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "nodes" {
  subnet_id                 = azurerm_subnet.nodes.id
  network_security_group_id = azurerm_network_security_group.nodes.id
}

resource "azurerm_public_ip" "node" {
  count               = var.node_count
  name                = "pip-${var.cluster_name}-${count.index}"
  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.tags
}

resource "azurerm_network_interface" "node" {
  count               = var.node_count
  name                = "nic-${var.cluster_name}-${count.index}"
  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location
  tags                = local.tags
  ip_configuration {
    name                          = "primary"
    subnet_id                     = azurerm_subnet.nodes.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.30.1.${10 + count.index}"
    public_ip_address_id          = azurerm_public_ip.node[count.index].id
  }
}

resource "azurerm_linux_virtual_machine" "node" {
  count                           = var.node_count
  name                            = "${var.cluster_name}-${count.index}"
  resource_group_name             = azurerm_resource_group.this.name
  location                        = azurerm_resource_group.this.location
  size                            = var.vm_size
  admin_username                  = "azureadmin"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.node[count.index].id]
  tags                            = local.tags

  identity {
    type = "SystemAssigned"
  }

  admin_ssh_key {
    username   = "azureadmin"
    public_key = var.ssh_public_key
  }
  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
  os_disk {
    name                 = "os-${var.cluster_name}-${count.index}"
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 32
  }
  boot_diagnostics {}
  lifecycle {
    prevent_destroy = true
  }
  depends_on = [azurerm_subnet_network_security_group_association.nodes]
}

resource "azurerm_managed_disk" "k3s" {
  count                = var.node_count
  name                 = "data-${var.cluster_name}-${count.index}"
  resource_group_name  = azurerm_resource_group.this.name
  location             = azurerm_resource_group.this.location
  storage_account_type = "StandardSSD_LRS"
  create_option        = "Empty"
  disk_size_gb         = 32
  tags                 = local.tags
  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_virtual_machine_data_disk_attachment" "k3s" {
  count              = var.node_count
  managed_disk_id    = azurerm_managed_disk.k3s[count.index].id
  virtual_machine_id = azurerm_linux_virtual_machine.node[count.index].id
  lun                = 0
  caching            = "None"
}

resource "random_password" "join" {
  length  = 48
  special = false
}

resource "azurerm_virtual_machine_extension" "k3s" {
  count                      = var.node_count
  name                       = "bootstrap-k3s"
  virtual_machine_id         = azurerm_linux_virtual_machine.node[count.index].id
  publisher                  = "Microsoft.Azure.Extensions"
  type                       = "CustomScript"
  type_handler_version       = "2.1"
  auto_upgrade_minor_version = true
  # Protected settings are secret in Azure but still present in private TF state.
  protected_settings = jsonencode({
    script = base64encode(templatefile("${path.module}/bootstrap-k3s.sh.tftpl", {
      token                  = random_password.join.result
      version                = var.k3s_version
      server                 = count.index == 0
      node_ip                = "10.30.1.${10 + count.index}"
      server_ip              = "10.30.1.10"
      node_name              = "${var.cluster_name}-${count.index}"
      auto_deallocate_script = file("${path.module}/../../../scripts/install-auto-deallocate.sh")
    }))
  })
  depends_on = [azurerm_virtual_machine_data_disk_attachment.k3s]
}
