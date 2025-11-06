resource "azurerm_resource_group" "rg" {
  name     = "${var.name_prefix}-rg"
  location = var.location
}

module "network" {
  source              = "../../modules/network"
  name_prefix         = var.name_prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  vnet_address_space  = var.vnet_address_space
  subnets             = var.subnets
}

module "app" {
  source              = "../../modules/appservice"
  name_prefix         = var.name_prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  subnet_app_id       = module.network.subnet_app_id
  keyvault_secret_sql_admin_uri = module.kv.sql_admin_password_secret_uri
  allowed_ip_cidrs    = var.allowed_ip_cidrs
}

module "kv" {
  source              = "../../modules/keyvault"
  name_prefix         = var.name_prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  tenant_id           = var.tenant_id
  sql_admin_password  = var.sql_admin_password

  web_front_mi_principal_id = module.app.frontend_principal_id
  web_back_mi_principal_id  = module.app.backend_principal_id
}

module "sql" {
  source              = "../../modules/sql"
  name_prefix         = var.name_prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  tenant_id           = var.tenant_id
  sql_admin_login     = var.sql_admin_login
  sql_admin_password  = var.sql_admin_password
  subnet_data_id      = module.network.subnet_data_id
  private_dns_zone_sql_id = module.network.private_dns_zone_sql_id
}

module "storage" {
  source              = "../../modules/storage"
  name_prefix         = var.name_prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  vnet_rg             = azurerm_resource_group.rg.name
  subnet_data_id      = module.network.subnet_data_id
  private_dns_zone_blob_id = module.network.private_dns_zone_blob_id
  frontend_identity_id = module.app.frontend_principal_id
  backend_identity_id  = module.app.backend_principal_id
}
