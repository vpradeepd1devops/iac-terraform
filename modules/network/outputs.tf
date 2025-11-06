output "vnet_id" { value = azurerm_virtual_network.vnet.id }
output "subnet_app_id" { value = azurerm_subnet.app.id }
output "subnet_data_id" { value = azurerm_subnet.data.id }
output "subnet_mgmt_id" { value = azurerm_subnet.management.id }
output "private_dns_zone_blob_id" { value = azurerm_private_dns_zone.blob.id }
output "private_dns_zone_sql_id"  { value = azurerm_private_dns_zone.sql.id }
