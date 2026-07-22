# Advisory: disabling public network access on an instance that is not vnet-integrated locks
# everything out, gateway and management plane alike; there is no private path left to reach it.
check "no_public_access_needs_a_network_path" {
  assert {
    condition = alltrue([
      for apim in values(var.api_managements) :
      apim.public_network_access_enabled || apim.virtual_network_type != "None"
    ])
    error_message = "An instance disables public network access without vnet integration; nothing will be able to reach it (advisory)."
  }
}
