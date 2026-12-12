# Built-in policy definitions, looked up by display name
data "azurerm_policy_definition" "require_tag" {
  display_name = "Require a tag on resources"
}
data "azurerm_policy_definition" "no_nic_public_ip" {
  display_name = "Network interfaces should not have public IPs"
}
data "azurerm_policy_definition" "allowed_locations" {
  display_name = "Allowed locations"
}

locals {
  sub_id = data.azurerm_subscription.current.id
  # Azure-managed resource groups whose resources Azure creates itself (they cannot carry our tags)
  policy_exclusions = [
    "${local.sub_id}/resourceGroups/${azurerm_kubernetes_cluster.aks.node_resource_group}",
    "${local.sub_id}/resourceGroups/NetworkWatcherRG",
  ]
}

# 1) Mandatory tags "Business Unit" and "Cost Centre"
resource "azurerm_subscription_policy_assignment" "tag" {
  for_each             = toset(["Business Unit", "Cost Centre"])
  name                 = "require-tag-${replace(lower(each.key), " ", "-")}"
  display_name         = "Require tag ${each.key} on resources"
  subscription_id      = local.sub_id
  policy_definition_id = data.azurerm_policy_definition.require_tag.id
  not_scopes           = local.policy_exclusions
  parameters           = jsonencode({ tagName = { value = each.key } })
  depends_on = [
    azurerm_kubernetes_cluster.aks,
    azurerm_key_vault_secret.s,
    azurerm_private_endpoint.pg,
    azurerm_private_endpoint.kv,
  ]
}

# 2) No public IPs on NICs
resource "azurerm_subscription_policy_assignment" "no_nic_pip" {
  name                 = "lne3-deny-nic-public-ip" # "deny-nic-public-ip" already existed on this subscription
  display_name         = "Network interfaces should not have public IPs (LNE3)"
  subscription_id      = local.sub_id
  policy_definition_id = data.azurerm_policy_definition.no_nic_public_ip.id
}

# 3) Only Central / South / West India
resource "azurerm_subscription_policy_assignment" "locations" {
  name                 = "allowed-locations-india"
  display_name         = "Allowed locations - Central, South, West India"
  subscription_id      = local.sub_id
  policy_definition_id = data.azurerm_policy_definition.allowed_locations.id
  parameters           = jsonencode({ listOfAllowedLocations = { value = ["centralindia", "southindia", "westindia"] } })
}
