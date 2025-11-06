variable "name_prefix" { type = string }
variable "location"    { type = string }
variable "resource_group_name" { type = string }
variable "tenant_id"   { type = string }

variable "web_front_mi_principal_id" { type = string }
variable "web_back_mi_principal_id"  { type = string }

variable "sql_admin_password" {
  type      = string
  sensitive = true
}
