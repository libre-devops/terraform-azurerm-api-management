output "gateway_urls" {
  description = "The gateway base URLs."
  value       = module.api_management.gateway_urls
}

output "ids" {
  description = "The instance ids."
  value       = module.api_management.ids
}
