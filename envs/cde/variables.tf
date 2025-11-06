variable "subscription_id" { type = string }
variable "tenant_id"       { type = string }
variable "location"        { type = string }
variable "name_prefix"     { type = string }

variable "vnet_address_space" {
  type = list(string)
  default = ["10.10.0.0/16"]
}

variable "subnets" {
  type = map(string)
  default = {
    app        = "10.10.1.0/24"
    data       = "10.10.2.0/24"
    management = "10.10.3.0/24"
  }
}

variable "sql_admin_login"    { type = string }
variable "sql_admin_password" { type = string }

variable "allowed_ip_cidrs" {
  type    = list(string)
  default = []
}
