resource "azurerm_service_plan" "asp" {
  name                = "${var.name_prefix}-asp"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = "P1v3"
}

resource "azurerm_linux_web_app" "frontend" {
  name                = "${var.name_prefix}-frontend"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.asp.id

  https_only                   = true
  
  identity { 
    type = "SystemAssigned" 
  }

  site_config {
    application_stack { node_version = "18-lts" }
    always_on = true
    vnet_route_all_enabled = true
    minimum_tls_version          = "1.2"
  }

  app_settings = {
    "SQL_ADMIN_PASSWORD__KV" = "@Microsoft.KeyVault(SecretUri=${var.keyvault_secret_sql_admin_uri})"
  }
}

resource "azurerm_linux_web_app" "backend" {
  name                = "${var.name_prefix}-backend"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.asp.id

  https_only                   = true

  identity { 
    type = "SystemAssigned" 
  }

  site_config {
    application_stack { python_version = "3.10" }
    always_on = true
    vnet_route_all_enabled = true
    minimum_tls_version          = "1.2"
  }

  app_settings = {
    "SQL_ADMIN_PASSWORD__KV" = "@Microsoft.KeyVault(SecretUri=${var.keyvault_secret_sql_admin_uri})"
  }
}

resource "azurerm_app_service_virtual_network_swift_connection" "front_vnet" {
  app_service_id = azurerm_linux_web_app.frontend.id
  subnet_id      = var.subnet_app_id
}

resource "azurerm_app_service_virtual_network_swift_connection" "back_vnet" {
  app_service_id = azurerm_linux_web_app.backend.id
  subnet_id      = var.subnet_app_id
}

resource "azurerm_app_service_ip_restriction" "frontend_ips" {
  for_each            = toset(var.allowed_ip_cidrs)
  resource_group_name = var.resource_group_name
  name                = "${var.name_prefix}-fe-${replace(each.value, "/", "-")}" #The each.value represents one IP address from our allowed_ip_cidrs list. The replace(each.value, "/", "-") function is used to sanitize the IP restriction rule names because Azure doesn’t allow / in resource names. It automatically converts IP CIDR notation like 49.205.12.33/32 into a valid name format such as 49.205.12.33-32. I kept it dynamic so we can scale to multiple IPs without hardcoding or renaming anything manually.
  priority            = 200
  action              = "Allow"
  ip_address          = each.value
  web_app_name        = azurerm_linux_web_app.frontend.name
}

resource "azurerm_app_service_ip_restriction" "backend_ips" {
  for_each            = toset(var.allowed_ip_cidrs)
  resource_group_name = var.resource_group_name
  name                = "${var.name_prefix}-be-${replace(each.value, "/", "-")}" #The each.value represents one IP address from our allowed_ip_cidrs list. The replace(each.value, "/", "-") function is used to sanitize the IP restriction rule names because Azure doesn’t allow / in resource names. It automatically converts IP CIDR notation like 49.205.12.33/32 into a valid name format such as 49.205.12.33-32. I kept it dynamic so we can scale to multiple IPs without hardcoding or renaming anything manually.
  priority            = 200
  action              = "Allow"
  ip_address          = each.value
  web_app_name        = azurerm_linux_web_app.backend.name
}
