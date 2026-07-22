locals {
  rg = provider::azurerm::parse_resource_id(var.resource_group_id)
}
