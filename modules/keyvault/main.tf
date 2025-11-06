resource "azurerm_key_vault" "kv" {
  name                        = "${var.name_prefix}kv${substr(replace(uuid(), "-", ""), 0, 6)}"
  location                    = var.location
  resource_group_name         = var.resource_group_name
  tenant_id                   = var.tenant_id
  sku_name                    = "standard"
  soft_delete_retention_days  = 7
  purge_protection_enabled    = false
  public_network_access_enabled = true
}

resource "azurerm_key_vault_access_policy" "front" {
  key_vault_id = azurerm_key_vault.kv.id
  tenant_id    = var.tenant_id
  object_id    = var.web_front_mi_principal_id
  secret_permissions = ["Get", "List"]
}

resource "azurerm_key_vault_access_policy" "back" {
  key_vault_id = azurerm_key_vault.kv.id
  tenant_id    = var.tenant_id
  object_id    = var.web_back_mi_principal_id
  secret_permissions = ["Get", "List"]
}

resource "azurerm_key_vault_secret" "sql_admin_password" {
  name         = "sql-admin-password"
  value        = var.sql_admin_password
  key_vault_id = azurerm_key_vault.kv.id
}
