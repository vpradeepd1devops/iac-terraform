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

    dynamic "ip_restriction" {
        for_each = var.allowed_ip_cidrs != null ? toset(var.allowed_ip_cidrs) : []
        content {
          ip_address = ip_restriction.value
          action     = "Allow"
          priority   = 200
          name       = "${var.name_prefix}-fe-${replace(ip_restriction.value, "/", "-")}"
        }
      }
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
    always_on = true
    vnet_route_all_enabled = true
    minimum_tls_version          = "1.2"

    dynamic "ip_restriction" {
      for_each = var.allowed_ip_cidrs != null ? toset(var.allowed_ip_cidrs) : []
      content {
        ip_address = ip_restriction.value
        action     = "Allow"
        priority   = 200
        name       = "${var.name_prefix}-be-${replace(ip_restriction.value, "/", "-")}"
      }
    }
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

