# ---------- PostgreSQL Flexible Server (reachable only via private endpoint) ----------
resource "random_password" "pg" {
  length           = 20
  special          = true
  override_special = "_-"
}

resource "azurerm_postgresql_flexible_server" "pg" {
  name                          = "${var.prefix}-pg"
  resource_group_name           = azurerm_resource_group.main.name
  location                      = var.location
  version                       = "16"
  sku_name                      = var.pg_sku
  storage_mb                    = 32768
  administrator_login           = "pgadmin"
  administrator_password        = random_password.pg.result
  public_network_access_enabled = false
  tags                          = var.tags

  lifecycle {
    ignore_changes = [zone]
  }
}

resource "azurerm_postgresql_flexible_server_database" "store" {
  name      = "store"
  server_id = azurerm_postgresql_flexible_server.pg.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

resource "azurerm_private_endpoint" "pg" {
  name                = "${var.prefix}-pg-pe"
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.pe.id
  tags                = var.tags

  private_service_connection {
    name                           = "pg"
    private_connection_resource_id = azurerm_postgresql_flexible_server.pg.id
    subresource_names              = ["postgresqlServer"]
    is_manual_connection           = false
  }
  private_dns_zone_group {
    name                 = "pg"
    private_dns_zone_ids = [azurerm_private_dns_zone.postgres.id]
  }
}

# ---------- Key Vault (secrets management) ----------
resource "azurerm_key_vault" "kv" {
  name                       = "${var.prefix}-kv"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.main.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  soft_delete_retention_days = 7
  purge_protection_enabled   = false
  tags                       = var.tags

  # Pipeline identity can manage secrets
  access_policy {
    tenant_id          = data.azurerm_client_config.current.tenant_id
    object_id          = data.azurerm_client_config.current.object_id
    secret_permissions = ["Get", "List", "Set", "Delete", "Purge", "Recover"]
  }
}

resource "azurerm_private_endpoint" "kv" {
  name                = "${var.prefix}-kv-pe"
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.pe.id
  tags                = var.tags

  private_service_connection {
    name                           = "kv"
    private_connection_resource_id = azurerm_key_vault.kv.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }
  private_dns_zone_group {
    name                 = "kv"
    private_dns_zone_ids = [azurerm_private_dns_zone.kv.id]
  }
}

locals {
  secrets = {
    "pg-admin-user"      = azurerm_postgresql_flexible_server.pg.administrator_login
    "pg-admin-password"  = random_password.pg.result
    "pg-host"            = azurerm_postgresql_flexible_server.pg.fqdn
    "pg-database"        = azurerm_postgresql_flexible_server_database.store.name
    "acr-admin-user"     = azurerm_container_registry.acr.admin_username
    "acr-admin-password" = azurerm_container_registry.acr.admin_password
  }
}

resource "azurerm_key_vault_secret" "s" {
  for_each     = nonsensitive(toset(keys(local.secrets)))
  name         = each.key
  value        = local.secrets[each.key]
  key_vault_id = azurerm_key_vault.kv.id
}
