variable "location"       { type = string }


variable "akv_enabled_for_disk_encryption"     { type = bool }
variable "akv_enabled_for_deployment"          { type = bool }
variable "akv_enabled_for_template_deployment" { type = bool }
variable "akv_soft_delete_retention_days"      { type = number }
variable "akv_purge_protection_enabled"        { type = bool }
variable "akv_sku_name"                        { type = string }

# optional (aktuell nicht genutzt in deinem Snippet)
variable "akv_object_id_application" {
  type        = string
  description = "AKV - ID of the Application to enable"
  default     = ""
}

variable "akv_object_id_akv_group" {
  type        = string
  description = "AKV - ID of the AD Group to enable"
  default     = ""
}


variable "customer_short" {
  type        = string
  description = "Subscription ID for the connectivity resources"
  default     = ""
}

variable "username" {
  type        = string
  description = "Username for the AKV access"
}


variable "fortinet_tags" {
  type = map(string)
  default = {
    "Cost Center" = "1070802030"
    "OPE" = "ZMG"
    "Responsible Team" = "IT Infrastructure"
  }
}