resource "azurerm_storage_account" "sa" {
  name                            = "${var.name_prefix}sa${substr(replace(uuid(), "-", ""), 0, 8)}"
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  allow_nested_items_to_be_public = false
  min_tls_version                 = "TLS1_2"
  shared_access_key_enabled       = false
  public_network_access_enabled   = false
  blob_properties {
    versioning_enabled = true
  }
}

resource "azurerm_storage_container" "assets" {
  name                  = "static-assets"
  storage_account_name  = azurerm_storage_account.sa.name
  container_access_type = "private"
}

resource "azurerm_private_endpoint" "sa_blob_pe" {
  name                = "${var.name_prefix}-pe-blob"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.subnet_data_id

  private_service_connection {
    name                           = "blobConnection"
    private_connection_resource_id = azurerm_storage_account.sa.id
    is_manual_connection           = false
    subresource_names              = ["blob"]
  }
}

resource "azurerm_private_dns_a_record" "sa_blob_record" {
  name                = azurerm_storage_account.sa.name
  zone_name           = "privatelink.blob.core.windows.net"
  resource_group_name = var.vnet_rg
  ttl                 = 300
  records             = [azurerm_private_endpoint.sa_blob_pe.private_service_connection[0].private_ip_address]
}

data "azurerm_role_definition" "blob_contributor" {
  name = "Storage Blob Data Contributor"
  scope = azurerm_storage_account.sa.id
}

resource "azurerm_role_assignment" "front_blob" {
  scope              = azurerm_storage_account.sa.id
  role_definition_id = data.azurerm_role_definition.blob_contributor.role_definition_id
  principal_id       = var.frontend_identity_id
}

resource "azurerm_role_assignment" "back_blob" {
  scope              = azurerm_storage_account.sa.id
  role_definition_id = data.azurerm_role_definition.blob_contributor.role_definition_id
  principal_id       = var.backend_identity_id
}
