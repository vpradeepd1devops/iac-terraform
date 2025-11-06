output "resource_group" { value = azurerm_resource_group.rg.name }
output "frontend_app"   { value = module.app.frontend_name }
output "backend_app"    { value = module.app.backend_name }
output "sql_server"     { value = module.sql.sql_server_name }
output "sql_db"         { value = module.sql.sql_database_name }
output "storage_account" { value = module.storage.storage_account_name }
output "key_vault" { value = module.kv.key_vault_name }
