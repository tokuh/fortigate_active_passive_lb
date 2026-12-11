
###################################################
# Key Vault
###################################################

module "key_vault" {
  source = "./modules/key_vault"

  location       = var.location
  username                            = var.username
  akv_enabled_for_disk_encryption     = var.akv_enabled_for_disk_encryption
  akv_enabled_for_deployment          = var.akv_enabled_for_deployment
  akv_enabled_for_template_deployment = var.akv_enabled_for_template_deployment
  akv_soft_delete_retention_days      = var.akv_soft_delete_retention_days
  akv_purge_protection_enabled        = var.akv_purge_protection_enabled
  akv_sku_name                        = var.akv_sku_name

  # optional:
  akv_object_id_application = var.akv_object_id_application
  akv_object_id_akv_group   = var.akv_object_id_akv_group
}



module "fortigate_elb" {
  source = "./modules/fortigate_active_passive_lb"
  #source = "git:://github.com/kuhlmant/Azure-Landing-Zone-1.git//opentofu/connectivity/modules/fortigate/active?ref=main"


  subscription_id = var.connectivity_id


  location = var.location
  
  # Fortigate VM
  password = module.key_vault.vpn_shared_key
  username = var.username
  prefix = var.prefix
  vnet = module.hub_vnet.virtual_network_hub_address_space
  hub_virtual_network_id = module.hub_vnet.virtual_network_hub_id
  hub_virtual_network_name = module.hub_vnet.virtual_network_hub_name
  hub_virtual_network_resource_group_name = module.hub_vnet.virtual_network_hub_resource_group_name
  hub_virtual_network_address_space = module.hub_vnet.virtual_network_hub_address_space
    #depends_on = [ module.hub_vnet ]
}


#########################################################
# Hub VNet
#########################################################

module "hub_vnet" {
  source = "./modules/hub_vnet"


  location       = var.location
  virtual_network_hub_address_space = var.virtual_network_hub_address_space
  rg_vnet                        = module.fortigate_elb.fortiage_rg

  # Wichtig: LAW ID als Input übergeben
  # Wenn LAW im Root liegt:
  #log_analytics_workspace_id = module.log_analytics.workspace_id
  # oder wenn LAW aus einem Modul kommt:
  # log_analytics_workspace_id = module.logging.log_analytics_workspace_id
    
    #azurerm_virtual_network.virtual_network_hub.id
    #module.hub_vnet.virtual_network_id

}