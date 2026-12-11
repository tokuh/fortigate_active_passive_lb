##############################################################################################################
#
# FortiGate Active/Passive High Availability with Azure Standard Load Balancer - External and Internal
# Terraform deployment template for Microsoft Azure
#
##############################################################################################################
/*
resource "azurerm_availability_set" "fgtavset" {
  name                = "${var.prefix}-FGT-AvailabilitySet"
  location            = var.location
  managed             = true
  resource_group_name = azurerm_resource_group.resourcegroup.name
}
*/
##############################################################################################################
# Resource Group
##############################################################################################################

resource "azurerm_resource_group" "resourcegroup" {
  name     = "rg-fortigate-prd-002"
  location = var.location
  tags = var.fortinet_tags
}
#/*
resource "azurerm_marketplace_agreement" "fortigate_payg" {
  publisher = "fortinet"
  offer     = "fortinet_fortigate-vm_v5"
  plan      = "fortinet_fg-vm_byol_2023_g2"
  #fortinet_fg-vm_payg_2023_g2


}
#*/
/*
resource "azurerm_marketplace_agreement" "fortigate" {
  publisher = "fortinet"
  offer     = "fortinet_fortigate-vm_v5"
  plan      = "fortinet_fg-vm"
}
*/
resource "azurerm_network_security_group" "fgtnsg" {
  name                = lower("nsg-${var.resource_prefix}")
  location            = var.location
  resource_group_name = azurerm_resource_group.resourcegroup.name
}

resource "azurerm_network_security_rule" "fgtnsgallowallout" {
  name                        = "AllowAllOutbound"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.fgtnsg.name
  priority                    = 100
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
}

resource "azurerm_network_security_rule" "fgtnsgallowallin" {
  name                        = "AllowAllInbound"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.fgtnsg.name
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
}
/*
resource "azurerm_network_security_rule" "external_allow_lb_probe" {
  name                        = "Allow-AzureLoadBalancer-Probe"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "8008"
  source_address_prefix       = "AzureLoadBalancer"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.fgtnsg.name
}
*/
variable "temporary_admin_source_cidrs" {
  description = "Temporary source address prefixes allowed to administer FortiGate through port1"
  type        = list(string)
  default     = ["80.245.137.112/28", "176.95.82.0/27"]
}

resource "azurerm_network_security_rule" "external_allow_temporary_admin" {
  count = length(var.temporary_admin_source_cidrs) > 0 ? 1 : 0

  name                        = "Allow-Temporary-FortiGate-Admin"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"

  destination_port_ranges = [
    "22",
    "443"
  ]

  source_address_prefixes = var.temporary_admin_source_cidrs

  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.fgtnsg.name
}

resource "azurerm_public_ip" "elbpip" {
  name                = lower("pip-elb-${var.resource_prefix}")
  location            = var.location
  resource_group_name = azurerm_resource_group.resourcegroup.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = format("%s-%s", lower(var.resource_prefix), "lb-pip")
}

resource "azurerm_lb" "elb" {
  name                = lower("elb-${var.resource_prefix}")
  location            = var.location
  resource_group_name = azurerm_resource_group.resourcegroup.name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                 = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet1.name}-FrontEnd")
    public_ip_address_id = azurerm_public_ip.elbpip.id
  }
}

resource "azurerm_lb_backend_address_pool" "elbbackend" {
  loadbalancer_id = azurerm_lb.elb.id
  name            = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet1.name}-BackEnd")
}

resource "azurerm_lb_probe" "elbprobe" {
  loadbalancer_id     = azurerm_lb.elb.id
  name                = "lbprobe"
  port                = 8008
  interval_in_seconds = 5
  number_of_probes    = 2
  protocol            = "Tcp"
}

resource "azurerm_lb_rule" "lbruletcp" {
  loadbalancer_id                = azurerm_lb.elb.id
  name                           = "PublicLBRule-FE1-http"
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet1.name}-FrontEnd")
  probe_id                       = azurerm_lb_probe.elbprobe.id
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.elbbackend.id]
}

resource "azurerm_lb_rule" "lbruleudp" {
  loadbalancer_id                = azurerm_lb.elb.id
  name                           = "PublicLBRule-FE1-udp10551"
  protocol                       = "Udp"
  frontend_port                  = 10551
  backend_port                   = 10551
  frontend_ip_configuration_name = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet1.name}-FrontEnd")
  probe_id                       = azurerm_lb_probe.elbprobe.id
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.elbbackend.id]
}

resource "azurerm_lb" "ilb" {
  name                = lower("ilb-${var.resource_prefix}")
  location            = var.location
  resource_group_name = azurerm_resource_group.resourcegroup.name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                          = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet2.name}-FrontEnd")
    subnet_id                     = azurerm_subnet.subnet2.id
    private_ip_address            = var.lb_internal_ipaddress
    private_ip_address_allocation = "Static"
  }
}

resource "azurerm_lb_backend_address_pool" "ilbbackend" {
  loadbalancer_id = azurerm_lb.ilb.id
  name            = lower("${var.prefix}-ILB-${azurerm_subnet.subnet2.name}-BackEnd")
}

resource "azurerm_lb_probe" "ilbprobe" {
  loadbalancer_id     = azurerm_lb.ilb.id
  name                = "lbprobe"
  port                = 8008
  interval_in_seconds = 5
  number_of_probes    = 2
  protocol            = "Tcp"
}

resource "azurerm_lb_rule" "lb_haports_rule" {
  loadbalancer_id                = azurerm_lb.ilb.id
  name                           = "lb_haports_rule"
  protocol                       = "All"
  frontend_port                  = 0
  backend_port                   = 0
  frontend_ip_configuration_name = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet2.name}-FrontEnd")
  probe_id                       = azurerm_lb_probe.ilbprobe.id
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.ilbbackend.id]
}

resource "azurerm_network_interface" "fgtaifcext" {
  name                           = lower("nic-ext-${var.prefix}1")
  location                       = azurerm_resource_group.resourcegroup.location
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  ip_forwarding_enabled          = true
  accelerated_networking_enabled = var.FGT_ACCELERATED_NETWORKING

  ip_configuration {
    name                          = "interface1"
    subnet_id                     = azurerm_subnet.subnet1.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fgt_ipaddress_a["1"]
  }
}

resource "azurerm_network_interface_security_group_association" "fgtaifcextnsg" {
  network_interface_id      = azurerm_network_interface.fgtaifcext.id
  network_security_group_id = azurerm_network_security_group.fgtnsg.id
}

resource "azurerm_network_interface_backend_address_pool_association" "fgtaifcext2elbbackendpool" {
  network_interface_id    = azurerm_network_interface.fgtaifcext.id
  ip_configuration_name   = "interface1"
  backend_address_pool_id = azurerm_lb_backend_address_pool.elbbackend.id
}

resource "azurerm_network_interface" "fgtaifcint" {
  name                           = lower("nic-int-${var.prefix}1")
  location                       = azurerm_resource_group.resourcegroup.location
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  ip_forwarding_enabled          = true
  accelerated_networking_enabled = var.FGT_ACCELERATED_NETWORKING

  ip_configuration {
    name                          = "interface1"
    subnet_id                     = azurerm_subnet.subnet2.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fgt_ipaddress_a["2"]
  }
}

resource "azurerm_network_interface_security_group_association" "fgtaifcintnsg" {
  network_interface_id      = azurerm_network_interface.fgtaifcint.id
  network_security_group_id = azurerm_network_security_group.fgtnsg.id
}

resource "azurerm_network_interface_backend_address_pool_association" "fgtaifcint2ilbbackendpool" {
  network_interface_id    = azurerm_network_interface.fgtaifcint.id
  ip_configuration_name   = "interface1"
  backend_address_pool_id = azurerm_lb_backend_address_pool.ilbbackend.id
}

resource "azurerm_network_interface" "fgtaifchasync" {
  name                           = lower("nic-hasync-${var.prefix}1")
  location                       = azurerm_resource_group.resourcegroup.location
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  ip_forwarding_enabled          = true
  accelerated_networking_enabled = var.FGT_ACCELERATED_NETWORKING

  ip_configuration {
    name                          = "interface1"
    subnet_id                     = azurerm_subnet.subnet3.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fgt_ipaddress_a["3"]
  }
}

resource "azurerm_network_interface_security_group_association" "fgtaifchasyncnsg" {
  network_interface_id      = azurerm_network_interface.fgtaifchasync.id
  network_security_group_id = azurerm_network_security_group.fgtnsg.id
}


resource "azurerm_lb_nat_rule" "fgt1_https" {
  name                           = "nat-fgt1-https"
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  loadbalancer_id                = azurerm_lb.elb.id
  protocol                       = "Tcp"
  frontend_port                  = 8443
  backend_port                   = 443
  frontend_ip_configuration_name = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet1.name}-FrontEnd")
}

resource "azurerm_lb_nat_rule" "fgt1_ssh" {
  name                           = "nat-fgt1-ssh"
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  loadbalancer_id                = azurerm_lb.elb.id
  protocol                       = "Tcp"
  frontend_port                  = 8022
  backend_port                   = 22
  frontend_ip_configuration_name = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet1.name}-FrontEnd")
}

resource "azurerm_lb_nat_rule" "fgt2_https" {
  name                           = "nat-fgt2-https"
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  loadbalancer_id                = azurerm_lb.elb.id
  protocol                       = "Tcp"
  frontend_port                  = 9443
  backend_port                   = 443
  frontend_ip_configuration_name = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet1.name}-FrontEnd")
}

resource "azurerm_lb_nat_rule" "fgt2_ssh" {
  name                           = "nat-fgt2-ssh"
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  loadbalancer_id                = azurerm_lb.elb.id
  protocol                       = "Tcp"
  frontend_port                  = 9022
  backend_port                   = 22
  frontend_ip_configuration_name = lower("vm-fortigate-prd-ILB-${azurerm_subnet.subnet1.name}-FrontEnd")
}

resource "azurerm_network_interface_nat_rule_association" "fgt1_https" {
  network_interface_id  = azurerm_network_interface.fgtaifcext.id
  ip_configuration_name = "interface1"
  nat_rule_id            = azurerm_lb_nat_rule.fgt1_https.id
}

resource "azurerm_network_interface_nat_rule_association" "fgt1_ssh" {
  network_interface_id  = azurerm_network_interface.fgtaifcext.id
  ip_configuration_name = "interface1"
  nat_rule_id            = azurerm_lb_nat_rule.fgt1_ssh.id
}

resource "azurerm_network_interface_nat_rule_association" "fgt2_https" {
  network_interface_id  = azurerm_network_interface.fgtbifcext.id
  ip_configuration_name = "interface1"
  nat_rule_id            = azurerm_lb_nat_rule.fgt2_https.id
}

resource "azurerm_network_interface_nat_rule_association" "fgt2_ssh" {
  network_interface_id  = azurerm_network_interface.fgtbifcext.id
  ip_configuration_name = "interface1"
  nat_rule_id            = azurerm_lb_nat_rule.fgt2_ssh.id
}

/*
resource "azurerm_network_security_rule" "temporary_admin_https" {
  name                        = "Allow-Temporary-Admin-HTTPS"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefixes     = ["149.249.136.93", "185.49.52.3", "91.143.107.100", "109.73.147.253", "85.237.25.100", "85.237.5.148"]
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.fgtnsg.name
}

resource "azurerm_network_security_rule" "temporary_admin_ssh" {
  name                        = "Allow-Temporary-Admin-SSH"
  priority                    = 120
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefixes     = ["149.249.136.93", "185.49.52.3", "91.143.107.100", "109.73.147.253", "85.237.25.100", "85.237.5.148"]
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.fgtnsg.name
}
*/

#185.49.52.3,91.143.107.100,109.73.147.253,85.237.25.100,85.237.5.148

#/*
# deprecated - use azurerm_public_ip resource instead
resource "azurerm_public_ip" "fgtamgmtpip" {
  name                = "pip-mgmt-${var.prefix}1"
  location            = var.location
  resource_group_name = azurerm_resource_group.resourcegroup.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = format("%s-%s", lower(var.prefix), "fgt-a-mgmt-pip")
}

resource "azurerm_network_interface" "fgtaifcmgmt" {
  name                           = "nic-mgmt-${var.prefix}1"
  location                       = azurerm_resource_group.resourcegroup.location
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  ip_forwarding_enabled          = false
  accelerated_networking_enabled = var.FGT_ACCELERATED_NETWORKING

  ip_configuration {
    name                          = "interface1"
    subnet_id                     = azurerm_subnet.subnet4.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fgt_ipaddress_a["4"]
    public_ip_address_id          = azurerm_public_ip.fgtamgmtpip.id
  }
}

resource "azurerm_network_security_group" "mgmt" {
  name                = lower("nsg-mgmt-${var.resource_prefix}")
  location            = var.location
  resource_group_name = azurerm_resource_group.resourcegroup.name
  tags = var.fortinet_tags
}

resource "azurerm_network_security_rule" "management_https" {
  name                        = "Allow-Trusted-Management-HTTPS"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefixes     = ["80.245.137.112/28", "176.95.82.0/27"]
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.mgmt.name
}

resource "azurerm_network_security_rule" "management_ssh" {
  name                        = "Allow-Trusted-Management-SSH"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefixes     = ["80.245.137.112/28", "176.95.82.0/27"]
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.mgmt.name
}
/*
resource "azurerm_network_security_rule" "management_ftm_push" {
  name                        = "Allow-FortiToken-Mobile-Push"
  priority                    = 120
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "4433"
  source_address_prefix       = "Internet"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.resourcegroup.name
  network_security_group_name = azurerm_network_security_group.mgmt.name
}
*/

resource "azurerm_network_interface_security_group_association" "fgtaifcmgmtnsg" {
  network_interface_id      = azurerm_network_interface.fgtaifcmgmt.id
  network_security_group_id = azurerm_network_security_group.mgmt.id
}
#*/
resource "azurerm_linux_virtual_machine" "fgtavm" {
  name                  = "${var.prefix}1"
  #zone                  = var.zone_active
  location              = azurerm_resource_group.resourcegroup.location
  resource_group_name   = azurerm_resource_group.resourcegroup.name
  network_interface_ids = [azurerm_network_interface.fgtaifcext.id, azurerm_network_interface.fgtaifcint.id, azurerm_network_interface.fgtaifchasync.id, azurerm_network_interface.fgtaifcmgmt.id]
  size                  = var.fgt_vmsize
  #availability_set_id   = azurerm_availability_set.fgtavset.id
  secure_boot_enabled = false
  vtpm_enabled        = false
  depends_on = [
  #azurerm_marketplace_agreement.fortinet_byol
]
      lifecycle {
        #prevent_destroy = true
      }
  identity {
    type = "SystemAssigned"
  }

  source_image_reference {
    publisher = "fortinet"
    offer     = "fortinet_fortigate-vm" #"fortinet_fortigate-vm_v5"
    sku       = var.FGT_IMAGE_SKU
    version   = var.FGT_VERSION
  }

  plan {
    publisher = "fortinet"
    product   = "fortinet_fortigate-vm"
    name      = var.FGT_IMAGE_SKU
  }

  os_disk {
    name                 = lower("osdisk-${var.prefix}1")
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  admin_username                  = var.username
  admin_password                  = var.password
  disable_password_authentication = false
  custom_data = base64encode(templatefile("${path.module}/customdata.tpl", {
    fgt_vm_name           = "${var.prefix}1"
    fgt_license_file      = var.FGT_BYOL_LICENSE_FILE_A
    fgt_license_fortiflex = var.FGT_BYOL_FORTIFLEX_LICENSE_TOKEN_A
    fgt_username          = var.username
    fgt_password          = var.password
    fgt_ssh_public_key    = var.FGT_SSH_PUBLIC_KEY_FILE
    fgt_config_ha         = var.FGT_CONFIG_HA
    fgt_external_ipaddr   = var.fgt_ipaddress_a["1"]
    fgt_external_mask     = var.subnetmask["1"]
    fgt_external_gw       = var.gateway_ipaddress["1"]
    fgt_internal_ipaddr   = var.fgt_ipaddress_a["2"]
    fgt_internal_mask     = var.subnetmask["2"]
    fgt_internal_gw       = var.gateway_ipaddress["2"]
    fgt_hasync_ipaddr     = var.fgt_ipaddress_a["3"]
    fgt_hasync_mask       = var.subnetmask["3"]
    fgt_hasync_gw         = var.gateway_ipaddress["3"]
    fgt_mgmt_ipaddr       = var.fgt_ipaddress_a["4"]
    fgt_mgmt_mask         = var.subnetmask["4"]
    fgt_mgmt_gw           = var.gateway_ipaddress["4"]
    fgt_ha_peerip         = var.fgt_ipaddress_b["3"]
    fgt_ha_priority       = "255"
    fgt_protected_net     = var.subnet["5"]
    vnet_network          = var.hub_virtual_network_address_space[0]
  }))

  boot_diagnostics {
  }

  tags = var.fortinet_tags
}

#resource "azurerm_managed_disk" "fgtavm-datadisk" {
#  name                 = "${var.prefix}-FGT-A-DATADISK"
#  location             = azurerm_resource_group.resourcegroup.location
#  resource_group_name  = azurerm_resource_group.resourcegroup.name
#  storage_account_type = "Standard_LRS"
#  create_option        = "Empty"
#  disk_size_gb         = 50
#}
#
#resource "azurerm_virtual_machine_data_disk_attachment" "fgtavm-datadisk-attach" {
#  managed_disk_id    = azurerm_managed_disk.fgtavm-datadisk.id
#  virtual_machine_id = azurerm_linux_virtual_machine.fgtavm.id
#  lun                = 0
#  caching            = "ReadWrite"
#}

resource "azurerm_network_interface" "fgtbifcext" {
  name                           = lower("nic-ext-${var.prefix}2")
  location                       = azurerm_resource_group.resourcegroup.location
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  ip_forwarding_enabled          = true
  accelerated_networking_enabled = var.FGT_ACCELERATED_NETWORKING

  ip_configuration {
    name                          = "interface1"
    subnet_id                     = azurerm_subnet.subnet1.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fgt_ipaddress_b["1"]
  }
}

resource "azurerm_network_interface_security_group_association" "fgtbifcextnsg" {
  network_interface_id      = azurerm_network_interface.fgtbifcext.id
  network_security_group_id = azurerm_network_security_group.fgtnsg.id
}

resource "azurerm_network_interface_backend_address_pool_association" "fgtbifcext2elbbackendpool" {
  network_interface_id    = azurerm_network_interface.fgtbifcext.id
  ip_configuration_name   = "interface1"
  backend_address_pool_id = azurerm_lb_backend_address_pool.elbbackend.id
}

resource "azurerm_network_interface" "fgtbifcint" {
  name                           = lower("nic-int-${var.prefix}2")
  location                       = azurerm_resource_group.resourcegroup.location
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  ip_forwarding_enabled          = true
  accelerated_networking_enabled = var.FGT_ACCELERATED_NETWORKING

  ip_configuration {
    name                          = "interface1"
    subnet_id                     = azurerm_subnet.subnet2.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fgt_ipaddress_b["2"]
  }
}

resource "azurerm_network_interface_security_group_association" "fgtbifcintnsg" {
  network_interface_id      = azurerm_network_interface.fgtbifcint.id
  network_security_group_id = azurerm_network_security_group.fgtnsg.id
}

resource "azurerm_network_interface_backend_address_pool_association" "fgtbifcint2ilbbackendpool" {
  network_interface_id    = azurerm_network_interface.fgtbifcint.id
  ip_configuration_name   = "interface1"
  backend_address_pool_id = azurerm_lb_backend_address_pool.ilbbackend.id
}

resource "azurerm_network_interface" "fgtbifchasync" {
  name                           = lower("nic-hasync-${var.prefix}2")
  location                       = azurerm_resource_group.resourcegroup.location
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  ip_forwarding_enabled          = true
  accelerated_networking_enabled = var.FGT_ACCELERATED_NETWORKING

  ip_configuration {
    name                          = "interface1"
    subnet_id                     = azurerm_subnet.subnet3.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fgt_ipaddress_b["3"]
  }
}

resource "azurerm_network_interface_security_group_association" "fgtbifchasyncnsg" {
  network_interface_id      = azurerm_network_interface.fgtbifchasync.id
  network_security_group_id = azurerm_network_security_group.fgtnsg.id
}
#/*
# deprecated - use azurerm_public_ip resource instead
resource "azurerm_public_ip" "fgtbmgmtpip" {
  name                = "pip-mgmt-${var.prefix}2"
  location            = var.location
  resource_group_name = azurerm_resource_group.resourcegroup.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = format("%s-%s", lower(var.prefix), "fgt-b-mgmt-pip")
}

resource "azurerm_network_interface" "fgtbifcmgmt" {
  name                           = "nic-mgmt-${var.prefix}2"
  location                       = azurerm_resource_group.resourcegroup.location
  resource_group_name            = azurerm_resource_group.resourcegroup.name
  ip_forwarding_enabled          = false
  accelerated_networking_enabled = var.FGT_ACCELERATED_NETWORKING

  ip_configuration {
    name                          = "interface1"
    subnet_id                     = azurerm_subnet.subnet4.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fgt_ipaddress_b["4"]
    public_ip_address_id          = azurerm_public_ip.fgtbmgmtpip.id
  }
}

resource "azurerm_network_interface_security_group_association" "fgtbifcmgmtnsg" {
  network_interface_id      = azurerm_network_interface.fgtbifcmgmt.id
  network_security_group_id = azurerm_network_security_group.mgmt.id
}
#*/
resource "azurerm_linux_virtual_machine" "fgtbvm" {
  name                  = lower("${var.prefix}2")
  #zone                  = var.zone_passive
  location              = azurerm_resource_group.resourcegroup.location
  resource_group_name   = azurerm_resource_group.resourcegroup.name
  network_interface_ids = [azurerm_network_interface.fgtbifcext.id, azurerm_network_interface.fgtbifcint.id, azurerm_network_interface.fgtbifchasync.id,azurerm_network_interface.fgtbifcmgmt.id]
  size                  = var.fgt_vmsize
  secure_boot_enabled = false
  vtpm_enabled        = false
  #availability_set_id   = azurerm_availability_set.fgtavset.id
    depends_on = [
      #azurerm_marketplace_agreement.fortinet_byol
]
      lifecycle {
        #prevent_destroy = true
      }

  identity {
    type = "SystemAssigned"
  }

  source_image_reference {
    publisher = "fortinet"
    offer     = "fortinet_fortigate-vm"
    sku       = var.FGT_IMAGE_SKU
    version   = var.FGT_VERSION
  }

  plan {
    publisher = "fortinet"
    product   = "fortinet_fortigate-vm"
    name      = var.FGT_IMAGE_SKU
  }

  os_disk {
    name                 = lower("osdisk-${var.prefix}2")
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  admin_username                  = var.username
  admin_password                  = var.password
  disable_password_authentication = false
  custom_data = base64encode(templatefile("${path.module}/customdata.tpl", {
    fgt_vm_name           = "${var.prefix}2"
    fgt_license_file      = var.FGT_BYOL_LICENSE_FILE_B
    fgt_license_fortiflex = var.FGT_BYOL_FORTIFLEX_LICENSE_TOKEN_B
    fgt_username          = var.username
    fgt_password          = var.password
    fgt_ssh_public_key    = var.FGT_SSH_PUBLIC_KEY_FILE
    fgt_config_ha         = var.FGT_CONFIG_HA
    fgt_external_ipaddr   = var.fgt_ipaddress_b["1"]
    fgt_external_mask     = var.subnetmask["1"]
    fgt_external_gw       = var.gateway_ipaddress["1"]
    fgt_internal_ipaddr   = var.fgt_ipaddress_b["2"]
    fgt_internal_mask     = var.subnetmask["2"]
    fgt_internal_gw       = var.gateway_ipaddress["2"]
    fgt_hasync_ipaddr     = var.fgt_ipaddress_b["3"]
    fgt_hasync_mask       = var.subnetmask["3"]
    fgt_hasync_gw         = var.gateway_ipaddress["3"]
    fgt_mgmt_ipaddr       = var.fgt_ipaddress_b["4"]
    fgt_mgmt_mask         = var.subnetmask["4"]
    fgt_mgmt_gw           = var.gateway_ipaddress["4"]
    fgt_ha_peerip         = var.fgt_ipaddress_a["3"]
    fgt_ha_priority       = "1"
    fgt_protected_net     = var.subnet["5"]
    vnet_network          = var.hub_virtual_network_address_space[0]
  }))

  boot_diagnostics {
  }

  tags = var.fortinet_tags
}

#resource "azurerm_managed_disk" "fgtbvm-datadisk" {
#  name                 = "${var.prefix}-FGT-B-DATADISK"
#  location             = azurerm_resource_group.resourcegroup.location
#  resource_group_name  = azurerm_resource_group.resourcegroup.name
#  storage_account_type = "Standard_LRS"
#  create_option        = "Empty"
#  disk_size_gb         = 50
#}
#
#resource "azurerm_virtual_machine_data_disk_attachment" "fgtbvm-datadisk-attach" {
#  managed_disk_id    = azurerm_managed_disk.fgtbvm-datadisk.id
#  virtual_machine_id = azurerm_linux_virtual_machine.fgtbvm.id
#  lun                = 0
#  caching            = "ReadWrite"
#}
#/*
data "azurerm_public_ip" "fgtamgmtpip" {
  name                = azurerm_public_ip.fgtamgmtpip.name
  resource_group_name = azurerm_resource_group.resourcegroup.name
  depends_on          = [azurerm_linux_virtual_machine.fgtavm]
}

data "azurerm_public_ip" "fgtbmgmtpip" {
  name                = azurerm_public_ip.fgtbmgmtpip.name
  resource_group_name = azurerm_resource_group.resourcegroup.name
  depends_on          = [azurerm_linux_virtual_machine.fgtbvm]
}
#*/
output "fgt_a_public_ip_address" {
  value = data.azurerm_public_ip.fgtamgmtpip.ip_address
}

output "fgt_b_public_ip_address" {
  value = data.azurerm_public_ip.fgtbmgmtpip.ip_address
}

data "azurerm_public_ip" "elbpip" {
  name                = azurerm_public_ip.elbpip.name
  resource_group_name = azurerm_resource_group.resourcegroup.name
  depends_on          = [azurerm_lb.elb]
}

output "elb_public_ip_address" {
  value = data.azurerm_public_ip.elbpip.ip_address
}

output "test" {
  value = var.FGT_BYOL_FORTIFLEX_LICENSE_TOKEN_A
}
