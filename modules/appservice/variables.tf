variable "name_prefix" { type = string }
variable "location"    { type = string }
variable "resource_group_name" { type = string }

variable "subnet_app_id" { type = string }
variable "keyvault_secret_sql_admin_uri" { type = string }

variable "allowed_ip_cidrs" {
  type    = list(string)
  default = []
}
