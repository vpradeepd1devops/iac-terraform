output "key_vault_id" { value = azurerm_key_vault.kv.id }
output "key_vault_name" { value = azurerm_key_vault.kv.name }
output "sql_admin_password_secret_id" { value = azurerm_key_vault_secret.sql_admin_password.id }
output "sql_admin_password_secret_uri" { value = azurerm_key_vault_secret.sql_admin_password.versionless_id }
