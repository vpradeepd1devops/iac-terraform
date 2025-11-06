variable "name_prefix" { type = string }
variable "location"    { type = string }
variable "resource_group_name" { type = string }
variable "tenant_id"   { type = string }

variable "sql_admin_login" { type = string }
variable "sql_admin_password" { type = string }

variable "subnet_data_id" { type = string }
variable "private_dns_zone_sql_id"  { type = string }
