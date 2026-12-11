variable "location" {
  type = string
}



variable "virtual_network_hub_address_space" {
  type        = list(string)
  description = "Hub vNet - Address Space"
}


variable "rg_vnet" {
  type        = string
  description = "RG für das Hub vNet"
default     = ""
}

variable "fortinet_tags" {
  type = map(string)
  default = {
    "Cost Center" = "1070802030"
    "OPE" = "ZMG"
    "Responsible Team" = "IT Infrastructure"
  }
}
