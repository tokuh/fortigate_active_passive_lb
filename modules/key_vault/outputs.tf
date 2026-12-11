output "resource_group_name" {
  description = "AKV Resource Group Name"
  value       = azurerm_resource_group.resource_group_akv.name
}

output "key_vault_id" {
  description = "Key Vault ID"
  value       = azurerm_key_vault.key_vault1.id
}

output "vpn_shared_key" {
  description = "VPN Shared Key (random_password)"
  value       = random_password.password_vpn.result
  sensitive   = true
}

# Wenn du es wirklich (wie bisher) im Output sehen willst:
output "forti_os_password" {
  description = "Legacy Output wie im Root (nonsensitive) – nicht empfohlen"
  value       = nonsensitive(random_password.password_vpn.result)
}