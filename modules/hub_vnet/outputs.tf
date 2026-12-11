output "resource_group_name" {
  description = "Name der Hub Resource Group"
  value       = azurerm_resource_group.resource_group_hub.name
}

output "resource_group_location" {
  description = "Location der Hub Resource Group"
  value       = azurerm_resource_group.resource_group_hub.location
}

output "virtual_network_id" {
  description = "ID des Hub VNet"
  value       = azurerm_virtual_network.virtual_network_hub.id
}

output "virtual_network_name" {
  description = "Name des Hub VNet"
  value       = azurerm_virtual_network.virtual_network_hub.name
}


output "virtual_network_hub_id" {
  description = "Resource ID of the hub virtual network"
  value       = azurerm_virtual_network.virtual_network_hub.id
}

output "virtual_network_hub_name" {
  description = "Name of the hub virtual network"
  value       = azurerm_virtual_network.virtual_network_hub.name
}

output "virtual_network_hub_resource_group_name" {
  description = "Resource group name of the hub virtual network"
  value       = azurerm_virtual_network.virtual_network_hub.resource_group_name
}

output "virtual_network_hub_location" {
  description = "Azure region of the hub virtual network"
  value       = azurerm_virtual_network.virtual_network_hub.location
}

output "virtual_network_hub_address_space" {
  description = "Address space of the hub virtual network"
  value       = azurerm_virtual_network.virtual_network_hub.address_space
}