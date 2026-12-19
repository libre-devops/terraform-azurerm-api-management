output "custom_domain_ids" {
  description = "Map of instance name to its custom-domain resource id, for instances that set one."
  value       = { for k, r in azurerm_api_management_custom_domain.this : k => r.id }
}

output "developer_portal_urls" {
  description = "Map of instance name to its developer portal URL."
  value       = { for k, r in azurerm_api_management.this : k => r.developer_portal_url }
}

output "gateway_regional_urls" {
  description = "Map of instance name to its regional gateway URL."
  value       = { for k, r in azurerm_api_management.this : k => r.gateway_regional_url }
}

output "gateway_urls" {
  description = "Map of instance name to its gateway base URL; MCP servers exposed through the instance live under it."
  value       = { for k, r in azurerm_api_management.this : k => r.gateway_url }
}

output "identity_principal_ids" {
  description = "Map of instance name to the system-assigned identity's principal id (null where it has none: identity None or UserAssigned only)."
  value       = { for k, r in azurerm_api_management.this : k => try(r.identity[0].principal_id, null) }
}

output "ids" {
  description = "Map of instance name to resource id."
  value       = { for k, r in azurerm_api_management.this : k => r.id }
}

output "ids_zipmap" {
  description = "Map of instance name to {name, id} for easy composition."
  value       = { for k, r in azurerm_api_management.this : k => { name = k, id = r.id } }
}

output "management_api_urls" {
  description = "Map of instance name to its management API URL."
  value       = { for k, r in azurerm_api_management.this : k => r.management_api_url }
}

output "portal_urls" {
  description = "Map of instance name to its legacy publisher portal URL."
  value       = { for k, r in azurerm_api_management.this : k => r.portal_url }
}

output "private_ip_addresses" {
  description = "Map of instance name to its private IP addresses (vnet-integrated instances)."
  value       = { for k, r in azurerm_api_management.this : k => r.private_ip_addresses }
}

output "public_ip_addresses" {
  description = "Map of instance name to its public IP addresses; the source addresses to allow-list on firewalled backends."
  value       = { for k, r in azurerm_api_management.this : k => r.public_ip_addresses }
}

output "scm_urls" {
  description = "Map of instance name to its SCM URL."
  value       = { for k, r in azurerm_api_management.this : k => r.scm_url }
}
