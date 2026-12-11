##############################################################################################################
#
# FortiGate Active/Passive High Availability with Azure Standard Load Balancer - External and Internal
# Terraform deployment template for Microsoft Azure
#
##############################################################################################################

# Prefix for all resources created for this deployment in Microsoft Azure
variable "prefix" {
  description = "Added name to each deployed resource"
  default     = "vm-fortigate-prd-00"
}

variable "resource_prefix" {
    description = "Added name to each deployed resource"
  default     = "vm-fortigate-prd"
}

#PRDGWCFW1 und PRDGWCFW2
#vnet-hub-prd-gwc
#rg-hubnetwork-prd-gwc
variable "location" {
  description = "Azure region"
}

variable "username" {
  description = "FortiGate administrator username"
  type        = string
}

variable "password" {
  description = "Initial FortiGate administrator password"
  type        = string
  sensitive   = true
}

variable "subscription_id" {
  description = "Connectivity subscription ID"
  type        = string

}

##############################################################################################################
# FortiGate license type
##############################################################################################################

variable "FGT_IMAGE_SKU" {
description = "FortiGate BYOL/FortiFlex x64 Generation 2 Marketplace SKU"
type = string
default = "fortinet_fg-vm_byol_76_g2"
}

variable "FGT_VERSION" {
  description = "FortiGate version by default the 'latest' available version in the Azure Marketplace is selected"
  type        = string
  default     = "7.6.8"
}

variable "FGT_BYOL_LICENSE_FILE_A" {
  default = ""
}

variable "FGT_BYOL_LICENSE_FILE_B" {
  default = ""
}

variable "FGT_BYOL_FORTIFLEX_LICENSE_TOKEN_A" {
  default = ""
}

variable "FGT_BYOL_FORTIFLEX_LICENSE_TOKEN_B" {
  default = ""
}

variable "FGT_SSH_PUBLIC_KEY_FILE" {
  default = ""
}

##############################################################################################################
# Accelerated Networking
# Only supported on specific VM series and CPU count: D/DSv2, D/DSv3, E/ESv3, F/FS, FSv2, and Ms/Mms
# https://azure.microsoft.com/en-us/blog/maximize-your-vm-s-performance-with-accelerated-networking-now-generally-available-for-both-windows-and-linux/
##############################################################################################################
variable "FGT_ACCELERATED_NETWORKING" {
  description = "Enable accelerated networking on supported FortiGate NICs"
  type        = bool
  default     = true
}
variable "FGT_CONFIG_HA" {
  description = "Automatically configures the FGCP HA configuration using cloudinit"
  type        = bool
  default     = true
}

##############################################################################################################
# Deployment in Microsoft Azure
##############################################################################################################

terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.58"
    }
  }
}


##############################################################################################################
# Accept the Terms license for the FortiGate Marketplace image
# This is a one-time agreement that needs to be accepted per subscription
# https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/marketplace_agreement
##############################################################################################################
/*
resource "azurerm_marketplace_agreement" "fortinet_byol" {
  publisher = "fortinet"
  offer     = "fortinet_fortigate-vm"
  plan      = "fortinet_fg-vm_byol_76_g2"

  # fortinet:fortinet_fortigate-vm:fortinet_fg-vm_byol_76_g2:7.6.8
}
*/
##############################################################################################################
# Static variables
##############################################################################################################

variable "vnet" {
  description = ""
  default     = "172.19.199.0/24"
}

variable "subnet" {
  type        = map(string)
  description = ""

  default = {
    "1" = "172.19.199.0/26"   # External
    "2" = "172.19.199.64/26"  # Internal
    "3" = "172.19.199.128/26" # HASYNC
    "4" = "172.19.199.192/26" # MGMT
    "5" = "10.62.49.0/22"   # Protected a
    "6" = "172.19.199.0/24"   # Protected b
  }
}

variable "subnetmask" {
  type        = map(string)
  description = ""

  default = {
    "1" = "26" # External
    "2" = "26" # Internal
    "3" = "26" # HASYNC
    "4" = "26" # MGMT
    #"5" = "24" # Protected a
    #"6" = "24" # Protected b
  }
}

variable "fgt_ipaddress_a" {
  type        = map(string)
  description = ""

  default = {
    "1" = "172.19.199.5"   # External
    "2" = "172.19.199.69"  # Internal
    "3" = "172.19.199.133" # HASYNC
    "4" = "172.19.199.197" # MGMT
  }
}

variable "fgt_ipaddress_b" {
  type        = map(string)
  description = ""

  default = {
    "1" = "172.19.199.6"   # External
    "2" = "172.19.199.70"  # Internal
    "3" = "172.19.199.134" # HASYNC
    "4" = "172.19.199.198" # MGMT
  }
}

variable "gateway_ipaddress" {
  type        = map(string)
  description = ""

  default = {
    "1" = "172.19.199.1"   # External
    "2" = "172.19.199.65"  # Internal
    "3" = "172.19.199.129" # HASYNC
    "4" = "172.19.199.193" # MGMT
  }
}

variable "lb_internal_ipaddress" {
  description = ""

  default = "172.19.199.68"
}

variable "fgt_vmsize" {
  default = "Standard_D4s_v7" #"Standard_D4als_v6" #"Standard_D8s_v5" #"Standard_D4ds_v5" #"Standard_F4s_v5" #"Standard_D4s_v5" Standard D4ls v7
}

variable "fortinet_tags" {
  type = map(string)
  default = {
    "Cost Center" = "1070802030"
    "OPE" = "ZMG"
    "Responsible Team" = "IT Infrastructure"
  }
}


##############################################################################################################

variable "zone_active" {
  description = "Availability Zone for the active FortiGate VM"
  type        = string
  default     = "1"

  validation {
    condition     = contains(["1", "2", "3"], var.zone_active)
    error_message = "zone_active must be 1, 2, or 3."
  }
}

variable "zone_passive" {
  description = "Availability Zone for the passive FortiGate VM"
  type        = string
  default     = "2"

  validation {
    condition     = contains(["1", "2", "3"], var.zone_passive)
    error_message = "zone_passive must be 1, 2, or 3."
  }
}


##################################################################
# Vnet Hub
##################################################################
variable "hub_virtual_network_id" {
  description = "Resource ID of the hub virtual network"
  type        = string
}

variable "hub_virtual_network_name" {
  description = "Name of the hub virtual network"
  type        = string
}

variable "hub_virtual_network_resource_group_name" {
  description = "Resource group name containing the hub virtual network"
  type        = string
}

variable "hub_virtual_network_address_space" {
  description = "Address space of the hub virtual network"
  type        = list(string)
}