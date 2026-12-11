

location = "westeurope" # siehe: https://github.com/claranet/terraform-azurerm-regions/blob/master/REGIONS.md
### Benamungs-Variable

# AKV
akv_enabled_for_disk_encryption = true
akv_enabled_for_deployment = true
akv_enabled_for_template_deployment = true
akv_soft_delete_retention_days = 7
akv_purge_protection_enabled = true
akv_sku_name = "standard"



akv_object_id_application = "8bd48e39-a49a-4ef9-afb0-f484606b9167" # ACP_SUL_AKV_READER --> Group with AppRegistrations
akv_object_id_akv_group = "b044a7f6-c35f-44e5-87c0-71d2ba5561f9" # ACP_SUL_AKV_ADMIN

###############################################################################

##### Virtual HUB Networks
#vNet Hub
virtual_network_hub_address_space = ["172.19.199.0/24"]


##########################################
# FortiGate Active-Passive Load Balancer
##########################################

username = "localadm"
#password = "FortiGate123!"