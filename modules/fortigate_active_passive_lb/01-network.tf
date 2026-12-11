##############################################################################################################
#
# FortiGate Active/Passive High Availability with Azure Standard Load Balancer - External and Internal
# Terraform deployment template for Microsoft Azure
#
##############################################################################################################
#
# Deployment of the virtual network
#
##############################################################################################################
/*
resource "azurerm_virtual_network" "vnet" {
  name                = "${var.prefix}-VNET"
  address_space       = [var.vnet]
  location            = azurerm_resource_group.resourcegroup.location
  resource_group_name = azurerm_resource_group.resourcegroup.name
}
*/


resource "azurerm_subnet" "subnet1" {
  name                 = lower("SNET-EXT-${var.resource_prefix}")
  resource_group_name = var.hub_virtual_network_resource_group_name
  virtual_network_name = var.hub_virtual_network_name
  address_prefixes     = [var.subnet["1"]]
}

resource "azurerm_subnet" "subnet2" {
  name                 = lower("SNET-INT-${var.resource_prefix}")
  resource_group_name  = var.hub_virtual_network_resource_group_name
  virtual_network_name = var.hub_virtual_network_name
  address_prefixes     = [var.subnet["2"]]
}

resource "azurerm_subnet" "subnet3" {
  name                 = lower("SNET-FGT-HASYNC-${var.resource_prefix}")
  resource_group_name  = var.hub_virtual_network_resource_group_name
  virtual_network_name = var.hub_virtual_network_name
  address_prefixes     = [var.subnet["3"]]
}

resource "azurerm_subnet" "subnet4" {
  name                 = lower("SNET-FGT-MGMT-${var.resource_prefix}")
  resource_group_name  = var.hub_virtual_network_resource_group_name
  virtual_network_name = var.hub_virtual_network_name
  address_prefixes     = [var.subnet["4"]]
}
/*
resource "azurerm_subnet" "subnet5" {
  name                 = "SNET-PROTECTED-A-${var.prefix}"
  resource_group_name  = var.hub_virtual_network_resource_group_name
  virtual_network_name = var.hub_virtual_network_name
  address_prefixes     = [var.subnet["5"]]
}

resource "azurerm_subnet_route_table_association" "subnet5rt" {
  subnet_id      = azurerm_subnet.subnet5.id
  route_table_id = azurerm_route_table.protectedaroute.id
}
*/
resource "azurerm_route_table" "protectedaroute" {
  name                = lower("rt-${var.resource_prefix}")
  location            = var.location
  resource_group_name = azurerm_resource_group.resourcegroup.name

  route {
    name                   = "VirtualNetwork"
    address_prefix         = one(var.vnet)
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.lb_internal_ipaddress
  }
  /*
  route {
    name           = "Subnet"
    address_prefix = var.hub_virtual_network_name
    next_hop_type  = "VnetLocal"
  }
  */
  route {
    name                   = "Default"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.lb_internal_ipaddress
  }
}
