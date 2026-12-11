

variable "connectivity_id" {
  type        = string
  description = "Connection - Subscription ID"
  default = "e415a28e-e901-4f16-9f62-d0b513022233"
}
/*

variable "client_id" {
  type        = string
  description = "Connection - Client ID"
}

variable "client_secret" {
  type        = string
  description = "Connection - Client Secret"
}

variable "tenant_id" {
  type        = string
  description = "Connection - Tenant ID"
}
*/
###############################################################################

##### Allgemein

variable "location" {
  type        = string
  description = "General - Location"
}
###################################################
# VNet
####################################################

variable "virtual_network_hub_address_space" {
  type        = list(string)
  description = "Hub vNet - Address Space"
}

#################################################
# AKV
################################################



variable "akv_object_id_application" {
  type        = string
  description = "AKV - ID of the Application to enable"
}

variable "akv_object_id_akv_group" {
  type        = string
  description = "AKV - ID of the AD Group to enable"
}

variable "akv_enabled_for_disk_encryption" {
  type = bool
  description = "AKV - Disk Encryption"  
}
variable "akv_enabled_for_deployment" {
  type = bool
  description = "AKV - Enabled Deployment"
}
variable "akv_enabled_for_template_deployment" {
  type = bool
  description = "AKV - Template Deployment"
}
variable "akv_soft_delete_retention_days" {
  type = number
  description = "AKV - delete retention days"
}
variable "akv_purge_protection_enabled" {
  type = bool
  description = "AKV - Protection Enabled"
}
variable "akv_sku_name" {
  type = string
  description = "AKV - SKU"
}


#########################################################
# Fortigate
#####################################################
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
#PRDGWCFW1 und PRDGWCFW2
#vnet-hub-prd-gwc
#rg-hubnetwork-prd-gwc


variable "username" {
  description = "FortiGate administrator username"
  type        = string
}

variable "password" {
  description = "Initial FortiGate administrator password"
  type        = string
  sensitive   = true
  default     = "Fortinet123!"
}



##############################################################################################################
# FortiGate license type
##############################################################################################################

variable "FGT_IMAGE_SKU" {
  description = "Azure Marketplace default image sku hourly (PAYG 'fortinet_fg-vm_payg_2023') or byol (Bring your own license 'fortinet_fg-vm')"
  #  default     = "fortinet_fg-vm_payg_2023"
  default = "fortinet_fg-vm"
}

variable "FGT_VERSION" {
  description = "FortiGate version by default the 'latest' available version in the Azure Marketplace is selected"
  type        = string
  default     = "7.6.6"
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



##############################################################################################################
# Accept the Terms license for the FortiGate Marketplace image
# This is a one-time agreement that needs to be accepted per subscription
# https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/marketplace_agreement
##############################################################################################################
#resource "azurerm_marketplace_agreement" "fortinet" {
#  publisher = "fortinet"
#  offer     = "fortinet_fortigate-vm_v5"
#  plan      = var.FGT_IMAGE_SKU
#}

##############################################################################################################
# Static variables
##############################################################################################################
/*
variable "vnet" {
  description = ""
  default     = "172.19.199.0/24"
}
*/
variable "subnet" {
  type        = map(string)
  description = ""

  default = {
    "1" = "172.19.199.0/26"   # External
    "2" = "172.19.199.64/26"  # Internal
    "3" = "172.19.199.128/26" # HASYNC
    "4" = "172.19.199.192/26" # MGMT
    "5" = "10.62.49.0/22"   # Protected a
    "6" = "10.62.5.0/24"   # Protected b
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
    "3" = "172.19.199.133" # HASYNC
    "4" = "172.19.199.193" # MGMT
  }
}

variable "lb_internal_ipaddress" {
  description = ""

  default = "172.19.199.68"
}

variable "fgt_vmsize" {
  default = "Standard_F4s"
}

variable "fortinet_tags" {
  type = map(string)
  default = {
    publisher : "Fortinet",
    template : "Active-Passive-ELB-ILB",
    provider : "7EB3B02F-50E5-4A3E-8CB8-2E12925831AP"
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