variable "name_prefix" { type = string }
variable "location"    { type = string }
variable "resource_group_name" { type = string }

variable "vnet_address_space" {
  type = list(string)
  default = ["10.10.0.0/16"]
}

variable "subnets" {
  description = "Map of subnet name => address prefix"
  type = map(string)
  default = {
    app         = "10.10.1.0/24"
    data        = "10.10.2.0/24"
    management  = "10.10.3.0/24"
  }
}
