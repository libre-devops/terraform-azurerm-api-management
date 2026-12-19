variable "api_managements" {
  description = <<DESC
API Management instances to create, keyed by instance name. The full azurerm_api_management
surface, typed, with secure-and-cheap defaults: sku_name defaults to Developer_1 (the no-SLA
development tier; every paid capability, none of the production cost), a system-assigned identity
is on by default (identity = { type = "None" } for none; UserAssigned and
"SystemAssigned, UserAssigned" take identity_ids), tenant access (the direct management API) is off by default, and the security
object's legacy protocol and cipher toggles all default off.

Custom hostnames are managed through the custom_domain object (the standalone custom-domain
resource, which updates domains without a full service update); the service-level
hostname_configuration block is deliberately not exposed, so there is exactly one way to do it.

sign_up, when enabled, requires its terms_of_service. delegation carries the portal sign-in and
subscription delegation endpoints. additional_locations and zones only mean anything on Premium.

public_network_access_enabled = false makes the gateway reachable only through a private endpoint
(gateway sub-resource; this module creates none, use the private-endpoint module). Azure accepts it
only on an existing instance that already has a private endpoint connected, so it must be true
when the instance is created: create with true, connect the endpoint, then set false. Tiers
without private endpoints (Consumption, BasicV2) and classic tiers injected into a virtual network
cannot disable it at all, and are refused at plan.
DESC
  type = map(object({
    publisher_name  = string
    publisher_email = string

    sku_name = optional(string, "Developer_1")

    notification_sender_email     = optional(string)
    min_api_version               = optional(string)
    client_certificate_enabled    = optional(bool)
    gateway_disabled              = optional(bool, false)
    public_ip_address_id          = optional(string)
    public_network_access_enabled = optional(bool, true)
    virtual_network_type          = optional(string, "None")
    virtual_network_subnet_id     = optional(string)
    zones                         = optional(list(string))
    http2_enabled                 = optional(bool, false)
    tenant_access_enabled         = optional(bool, false)
    sign_in_enabled               = optional(bool)

    # Identity. Unset means SystemAssigned; type "None" means no identity.
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string))
    }))

    security = optional(object({
      backend_ssl30_enabled                               = optional(bool, false)
      backend_tls10_enabled                               = optional(bool, false)
      backend_tls11_enabled                               = optional(bool, false)
      frontend_ssl30_enabled                              = optional(bool, false)
      frontend_tls10_enabled                              = optional(bool, false)
      frontend_tls11_enabled                              = optional(bool, false)
      triple_des_ciphers_enabled                          = optional(bool, false)
      tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled = optional(bool, false)
      tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled = optional(bool, false)
      tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled   = optional(bool, false)
      tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled   = optional(bool, false)
      tls_rsa_with_aes128_cbc_sha256_ciphers_enabled      = optional(bool, false)
      tls_rsa_with_aes128_cbc_sha_ciphers_enabled         = optional(bool, false)
      tls_rsa_with_aes128_gcm_sha256_ciphers_enabled      = optional(bool, false)
      tls_rsa_with_aes256_gcm_sha384_ciphers_enabled      = optional(bool, false)
      tls_rsa_with_aes256_cbc_sha256_ciphers_enabled      = optional(bool, false)
      tls_rsa_with_aes256_cbc_sha_ciphers_enabled         = optional(bool, false)
    }), {})

    sign_up = optional(object({
      enabled = bool
      terms_of_service = object({
        enabled          = bool
        consent_required = bool
        text             = optional(string)
      })
    }))

    delegation = optional(object({
      subscriptions_enabled     = optional(bool, false)
      user_registration_enabled = optional(bool, false)
      url                       = optional(string)
      validation_key            = optional(string)
    }))

    certificates = optional(list(object({
      encoded_certificate  = string
      store_name           = string
      certificate_password = optional(string)
    })), [])

    additional_locations = optional(list(object({
      location                  = string
      capacity                  = optional(number)
      zones                     = optional(list(string))
      public_ip_address_id      = optional(string)
      gateway_disabled          = optional(bool)
      virtual_network_subnet_id = optional(string)
    })), [])

    custom_domain = optional(object({
      gateway = optional(list(object({
        host_name                       = string
        certificate                     = optional(string)
        certificate_password            = optional(string)
        key_vault_certificate_id        = optional(string)
        negotiate_client_certificate    = optional(bool)
        ssl_keyvault_identity_client_id = optional(string)
        default_ssl_binding             = optional(bool)
      })), [])
      management = optional(list(object({
        host_name                       = string
        certificate                     = optional(string)
        certificate_password            = optional(string)
        key_vault_certificate_id        = optional(string)
        negotiate_client_certificate    = optional(bool)
        ssl_keyvault_identity_client_id = optional(string)
      })), [])
      portal = optional(list(object({
        host_name                       = string
        certificate                     = optional(string)
        certificate_password            = optional(string)
        key_vault_certificate_id        = optional(string)
        negotiate_client_certificate    = optional(bool)
        ssl_keyvault_identity_client_id = optional(string)
      })), [])
      developer_portal = optional(list(object({
        host_name                       = string
        certificate                     = optional(string)
        certificate_password            = optional(string)
        key_vault_certificate_id        = optional(string)
        negotiate_client_certificate    = optional(bool)
        ssl_keyvault_identity_client_id = optional(string)
      })), [])
      scm = optional(list(object({
        host_name                       = string
        certificate                     = optional(string)
        certificate_password            = optional(string)
        key_vault_certificate_id        = optional(string)
        negotiate_client_certificate    = optional(bool)
        ssl_keyvault_identity_client_id = optional(string)
      })), [])
    }))
  }))

  validation {
    condition = alltrue([
      for apim in values(var.api_managements) :
      can(regex("^(Consumption|Developer|Basic|Standard|Premium|BasicV2|StandardV2|PremiumV2)_\\d+$", apim.sku_name))
    ])
    error_message = "sku_name must be Tier_Capacity, for example Developer_1 or Premium_2."
  }

  validation {
    condition = alltrue([
      for apim in values(var.api_managements) :
      apim.identity == null || contains(["None", "SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], try(apim.identity.type, ""))
    ])
    error_message = "identity.type must be None, SystemAssigned, UserAssigned or \"SystemAssigned, UserAssigned\" (leave identity unset for SystemAssigned)."
  }

  validation {
    condition = alltrue([
      for apim in values(var.api_managements) : apim.identity == null ? true : (
        strcontains(try(apim.identity.type, ""), "UserAssigned") ? length(coalesce(try(apim.identity.identity_ids, null), [])) > 0 : length(coalesce(try(apim.identity.identity_ids, null), [])) == 0
      )
    ])
    error_message = "identity_ids is required for a UserAssigned identity type and not allowed for None or SystemAssigned."
  }

  validation {
    condition = alltrue([
      for apim in values(var.api_managements) :
      contains(["None", "External", "Internal"], apim.virtual_network_type)
    ])
    error_message = "virtual_network_type must be None, External, or Internal."
  }

  validation {
    condition = alltrue([
      for apim in values(var.api_managements) :
      apim.virtual_network_type == "None" || apim.virtual_network_subnet_id != null
    ])
    error_message = "External and Internal virtual network modes need virtual_network_subnet_id."
  }

  # Public network access can only be turned off once a private endpoint is connected, so a tier
  # that cannot take one can never turn it off.
  validation {
    condition = alltrue([
      for apim in values(var.api_managements) :
      apim.public_network_access_enabled || !contains(["Consumption", "BasicV2"], split("_", apim.sku_name)[0])
    ])
    error_message = "Consumption and BasicV2 have no private endpoint support, so public_network_access_enabled cannot be false on them."
  }

  # Classic tiers take no private endpoint while injected into a virtual network (v2 tiers do).
  validation {
    condition = alltrue([
      for apim in values(var.api_managements) :
      apim.public_network_access_enabled || apim.virtual_network_type == "None" || contains(["StandardV2", "PremiumV2"], split("_", apim.sku_name)[0])
    ])
    error_message = "A classic-tier instance injected into a virtual network (virtual_network_type External or Internal) cannot take a private endpoint, so public_network_access_enabled cannot be false on it. Virtual network injection is the private path there: use Internal mode."
  }
}

variable "location" {
  description = "The location the API Management instances are deployed to."
  type        = string
}

variable "resource_group_id" {
  description = "Resource id of the resource group to deploy into; the name is parsed from it, per the estate's pass-ids principle."
  type        = string
}

variable "tags" {
  description = "Tags applied to every instance."
  type        = map(string)
  default     = {}
}
