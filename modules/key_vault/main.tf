resource "azurerm_resource_group" "resource_group_akv" {
  name     = lower("rg-fortigate-kv-prd-001")
  location = var.location
  tags = var.fortinet_tags
  lifecycle {
    ignore_changes = [tags]
  }
}

# Shared Key / Passwortgenerator (wird von VPN genutzt)
resource "random_password" "password_vpn" {
  length           = 32
  special          = true
  override_special = "!#$%&*-_=+?"
  min_lower        = 8
  min_numeric      = 8
  min_special      = 8
  min_upper        = 8
}

# Tenant / Principal aus aktuellem Provider-Kontext
data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "key_vault1" {
  name                            = lower("kv-fortigate-prd-001" ) #"kv-test-5846"#
  location                        = var.location
  resource_group_name             = azurerm_resource_group.resource_group_akv.name

  enabled_for_disk_encryption     = var.akv_enabled_for_disk_encryption
  enabled_for_deployment          = var.akv_enabled_for_deployment
  enabled_for_template_deployment = var.akv_enabled_for_template_deployment

  tenant_id                  = data.azurerm_client_config.current.tenant_id
  soft_delete_retention_days = var.akv_soft_delete_retention_days
  purge_protection_enabled   = var.akv_purge_protection_enabled
  sku_name                   = var.akv_sku_name
  rbac_authorization_enabled = true
  lifecycle {
    ignore_changes = [tags]
  }
}

resource "azurerm_key_vault_secret" "vpn_shared_key" {
  name         = "fortigate-localadm"
  value        = random_password.password_vpn.result
  key_vault_id = azurerm_key_vault.key_vault1.id
  lifecycle {
    ignore_changes = [tags]
  }
  content_type = "${var.username}-login"

}
/*
# RBAC: Secrets Officer
resource "azurerm_role_assignment" "kv_secrets_officer" {
  scope                = azurerm_key_vault.key_vault1.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# RBAC: Key Vault Administrator
resource "azurerm_role_assignment" "kv_administrator" {
  scope                = azurerm_key_vault.key_vault1.id
  role_definition_name = "Key Vault Administrator"
  principal_id         = data.azurerm_client_config.current.object_id
}
*/