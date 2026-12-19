locals {
  rg = provider::azurerm::parse_resource_id(var.resource_group_id)

  # System-assigned unless the caller says otherwise: identity = { type = "None" } opts out.
  identities = {
    for k, apim in var.api_managements : k => (
      apim.identity == null ? { type = "SystemAssigned", identity_ids = tolist(null) } :
      apim.identity.type == "None" ? null : apim.identity
    )
  }
}
