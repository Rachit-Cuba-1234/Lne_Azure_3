terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.14" }
    random  = { source = "hashicorp/random", version = "~> 3.6" }
  }
  # Values are passed by the pipeline (terraform init -backend-config=...)
  backend "azurerm" {}
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = true
    }
  }
}

data "azurerm_client_config" "current" {}
data "azurerm_subscription" "current" {}

variable "prefix" {
  description = "Short unique lowercase prefix (letters+digits) used in all resource names"
  type        = string
  default     = "lnerb1212"
}

variable "location" {
  type    = string
  default = "centralindia"
}

variable "aks_vm_size" {
  type    = string
  default = "Standard_D2s_v5"
}

variable "pg_sku" {
  type    = string
  default = "GP_Standard_D2ds_v5"
}

variable "tags" {
  type = map(string)
  default = {
    "Business Unit" = "LNE"
    "Cost Centre"   = "CC-1001"
    "Cost Center"   = "CC-1001" # required by a policy that already existed on this subscription
  }
}

output "resource_group" { value = azurerm_resource_group.main.name }
output "aks_name" { value = azurerm_kubernetes_cluster.aks.name }
output "acr_login_server" { value = azurerm_container_registry.acr.login_server }
output "key_vault_name" { value = azurerm_key_vault.kv.name }
output "postgres_fqdn" { value = azurerm_postgresql_flexible_server.pg.fqdn }
output "postgres_db" { value = azurerm_postgresql_flexible_server_database.store.name }
