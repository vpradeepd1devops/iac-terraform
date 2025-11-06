variable "name_prefix" { type = string }
variable "location"    { type = string }
variable "resource_group_name" { type = string }
variable "vnet_rg" { type = string }
variable "subnet_data_id" { type = string }
variable "private_dns_zone_blob_id" { type = string }

variable "frontend_identity_id" { type = string }
variable "backend_identity_id"  { type = string }
