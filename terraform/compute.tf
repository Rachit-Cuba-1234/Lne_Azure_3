# ---------- Azure Container Registry (Basic SKU) ----------
resource "azurerm_container_registry" "acr" {
  name                = "${var.prefix}acr"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  sku                 = "Basic"
  admin_enabled       = true
  tags                = var.tags
}

# ---------- Private AKS cluster ----------
resource "azurerm_kubernetes_cluster" "aks" {
  name                    = "${var.prefix}-aks"
  location                = var.location
  resource_group_name     = azurerm_resource_group.main.name
  dns_prefix              = "${var.prefix}-aks"
  node_resource_group     = "${var.prefix}-aks-nodes-rg"
  private_cluster_enabled = true
  sku_tier                = "Free"
  tags                    = var.tags

  default_node_pool {
    name           = "system"
    node_count     = 2
    vm_size        = var.aks_vm_size
    vnet_subnet_id = azurerm_subnet.aks.id
    tags           = var.tags
    upgrade_settings {
      max_surge = "10%"
    }
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin    = "azure"
    network_policy    = "azure" # enforces the backend NetworkPolicy
    load_balancer_sku = "standard"
    service_cidr      = "10.0.0.0/16"
    dns_service_ip    = "10.0.0.10"
  }
}

resource "azurerm_role_assignment" "aks_subnet" {
  scope                = azurerm_subnet.aks.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_kubernetes_cluster.aks.identity[0].principal_id
}

resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                            = azurerm_container_registry.acr.id
  role_definition_name             = "AcrPull"
  principal_id                     = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
  skip_service_principal_aad_check = true
}
