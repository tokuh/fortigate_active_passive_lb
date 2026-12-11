resource "azurerm_resource_group" "resource_group_hub" {
  #provider = azurerm.connectivity
  name     = "rg-hub-vnet-prd-we-002" #"${var.rg}-${var.location_short}-${var.hub}${var.staging}${var.bu}-01"
  location = var.location
  tags = var.fortinet_tags
}

resource "azurerm_virtual_network" "virtual_network_hub" {
  #provider            = azurerm.connectivity
  name                = "vnet-hub-prd-we-002" #"${var.vnet}-${var.location_short}-${var.hub}${var.staging}${var.bu}"
  resource_group_name = azurerm_resource_group.resource_group_hub.name
  location            = azurerm_resource_group.resource_group_hub.location
  address_space       = var.virtual_network_hub_address_space

  lifecycle {
    ignore_changes = [tags]
  }
}

data "azurerm_monitor_diagnostic_categories" "hub" {
  #provider    = azurerm.connectivity
  resource_id = azurerm_virtual_network.virtual_network_hub.id
}

/*
resource "azurerm_monitor_diagnostic_setting" "hub_diag" {
  #provider                   = azurerm.connectivity
  name                       = var.diag_name
  target_resource_id         = azurerm_virtual_network.virtual_network_hub.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = data.azurerm_monitor_diagnostic_categories.hub.log_category_types
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = data.azurerm_monitor_diagnostic_categories.hub.metrics
    content {
      category = enabled_metric.value
    }
  }
}
*/