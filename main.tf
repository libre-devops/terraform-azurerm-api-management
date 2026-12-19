resource "azurerm_api_management" "this" {
  for_each = var.api_managements

  resource_group_name = local.rg.resource_group_name
  location            = var.location
  tags                = var.tags

  name            = each.key
  publisher_name  = each.value.publisher_name
  publisher_email = each.value.publisher_email
  sku_name        = each.value.sku_name

  notification_sender_email     = each.value.notification_sender_email
  min_api_version               = each.value.min_api_version
  client_certificate_enabled    = each.value.client_certificate_enabled
  gateway_disabled              = each.value.gateway_disabled
  public_ip_address_id          = each.value.public_ip_address_id
  public_network_access_enabled = each.value.public_network_access_enabled
  virtual_network_type          = each.value.virtual_network_type
  zones                         = each.value.zones

  dynamic "identity" {
    for_each = local.identities[each.key] == null ? [] : [local.identities[each.key]]

    content {
      type         = identity.value.type
      identity_ids = identity.value.identity_ids
    }
  }

  protocols {
    http2_enabled = each.value.http2_enabled
  }

  # Emitted always, so the secure posture (legacy protocols and weak ciphers off) is explicit in
  # state and plan rather than an absent block relying on provider defaults.
  security {
    backend_ssl30_enabled                               = each.value.security.backend_ssl30_enabled
    backend_tls10_enabled                               = each.value.security.backend_tls10_enabled
    backend_tls11_enabled                               = each.value.security.backend_tls11_enabled
    frontend_ssl30_enabled                              = each.value.security.frontend_ssl30_enabled
    frontend_tls10_enabled                              = each.value.security.frontend_tls10_enabled
    frontend_tls11_enabled                              = each.value.security.frontend_tls11_enabled
    triple_des_ciphers_enabled                          = each.value.security.triple_des_ciphers_enabled
    tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled = each.value.security.tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled
    tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled = each.value.security.tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled
    tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled   = each.value.security.tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled
    tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled   = each.value.security.tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled
    tls_rsa_with_aes128_cbc_sha256_ciphers_enabled      = each.value.security.tls_rsa_with_aes128_cbc_sha256_ciphers_enabled
    tls_rsa_with_aes128_cbc_sha_ciphers_enabled         = each.value.security.tls_rsa_with_aes128_cbc_sha_ciphers_enabled
    tls_rsa_with_aes128_gcm_sha256_ciphers_enabled      = each.value.security.tls_rsa_with_aes128_gcm_sha256_ciphers_enabled
    tls_rsa_with_aes256_gcm_sha384_ciphers_enabled      = each.value.security.tls_rsa_with_aes256_gcm_sha384_ciphers_enabled
    tls_rsa_with_aes256_cbc_sha256_ciphers_enabled      = each.value.security.tls_rsa_with_aes256_cbc_sha256_ciphers_enabled
    tls_rsa_with_aes256_cbc_sha_ciphers_enabled         = each.value.security.tls_rsa_with_aes256_cbc_sha_ciphers_enabled
  }

  tenant_access {
    enabled = each.value.tenant_access_enabled
  }

  dynamic "virtual_network_configuration" {
    for_each = each.value.virtual_network_subnet_id != null ? [each.value.virtual_network_subnet_id] : []
    content {
      subnet_id = virtual_network_configuration.value
    }
  }

  dynamic "sign_in" {
    for_each = each.value.sign_in_enabled != null ? [each.value.sign_in_enabled] : []
    content {
      enabled = sign_in.value
    }
  }

  dynamic "sign_up" {
    for_each = each.value.sign_up != null ? [each.value.sign_up] : []
    content {
      enabled = sign_up.value.enabled

      terms_of_service {
        enabled          = sign_up.value.terms_of_service.enabled
        consent_required = sign_up.value.terms_of_service.consent_required
        text             = sign_up.value.terms_of_service.text
      }
    }
  }

  dynamic "delegation" {
    for_each = each.value.delegation != null ? [each.value.delegation] : []
    content {
      subscriptions_enabled     = delegation.value.subscriptions_enabled
      user_registration_enabled = delegation.value.user_registration_enabled
      url                       = delegation.value.url
      validation_key            = delegation.value.validation_key
    }
  }

  dynamic "certificate" {
    for_each = each.value.certificates
    content {
      encoded_certificate  = certificate.value.encoded_certificate
      store_name           = certificate.value.store_name
      certificate_password = certificate.value.certificate_password
    }
  }

  dynamic "additional_location" {
    for_each = each.value.additional_locations
    content {
      location             = additional_location.value.location
      capacity             = additional_location.value.capacity
      zones                = additional_location.value.zones
      public_ip_address_id = additional_location.value.public_ip_address_id
      gateway_disabled     = additional_location.value.gateway_disabled

      dynamic "virtual_network_configuration" {
        for_each = additional_location.value.virtual_network_subnet_id != null ? [additional_location.value.virtual_network_subnet_id] : []
        content {
          subnet_id = virtual_network_configuration.value
        }
      }
    }
  }
}

# Custom hostnames ride the standalone resource rather than the service's hostname_configuration
# block: domains then change without a full (slow) service update, and there is exactly one way to
# do it in this module.
resource "azurerm_api_management_custom_domain" "this" {
  for_each = { for k, v in var.api_managements : k => v.custom_domain if v.custom_domain != null }

  api_management_id = azurerm_api_management.this[each.key].id

  dynamic "gateway" {
    for_each = each.value.gateway
    content {
      host_name                       = gateway.value.host_name
      certificate                     = gateway.value.certificate
      certificate_password            = gateway.value.certificate_password
      key_vault_certificate_id        = gateway.value.key_vault_certificate_id
      negotiate_client_certificate    = gateway.value.negotiate_client_certificate
      ssl_keyvault_identity_client_id = gateway.value.ssl_keyvault_identity_client_id
      default_ssl_binding             = gateway.value.default_ssl_binding
    }
  }

  dynamic "management" {
    for_each = each.value.management
    content {
      host_name                       = management.value.host_name
      certificate                     = management.value.certificate
      certificate_password            = management.value.certificate_password
      key_vault_certificate_id        = management.value.key_vault_certificate_id
      negotiate_client_certificate    = management.value.negotiate_client_certificate
      ssl_keyvault_identity_client_id = management.value.ssl_keyvault_identity_client_id
    }
  }

  dynamic "portal" {
    for_each = each.value.portal
    content {
      host_name                       = portal.value.host_name
      certificate                     = portal.value.certificate
      certificate_password            = portal.value.certificate_password
      key_vault_certificate_id        = portal.value.key_vault_certificate_id
      negotiate_client_certificate    = portal.value.negotiate_client_certificate
      ssl_keyvault_identity_client_id = portal.value.ssl_keyvault_identity_client_id
    }
  }

  dynamic "developer_portal" {
    for_each = each.value.developer_portal
    content {
      host_name                       = developer_portal.value.host_name
      certificate                     = developer_portal.value.certificate
      certificate_password            = developer_portal.value.certificate_password
      key_vault_certificate_id        = developer_portal.value.key_vault_certificate_id
      negotiate_client_certificate    = developer_portal.value.negotiate_client_certificate
      ssl_keyvault_identity_client_id = developer_portal.value.ssl_keyvault_identity_client_id
    }
  }

  dynamic "scm" {
    for_each = each.value.scm
    content {
      host_name                       = scm.value.host_name
      certificate                     = scm.value.certificate
      certificate_password            = scm.value.certificate_password
      key_vault_certificate_id        = scm.value.key_vault_certificate_id
      negotiate_client_certificate    = scm.value.negotiate_client_certificate
      ssl_keyvault_identity_client_id = scm.value.ssl_keyvault_identity_client_id
    }
  }
}
