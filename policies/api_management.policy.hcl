# The secure defaults of this module's API Management instances. In an HCP Terraform or Terraform
# Enterprise policy set they check every azurerm_api_management in a plan, whichever module or resource
# block it comes from.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

# Without a security block, azurerm turns the old protocols and the weak ciphers off itself, so no
# block is right too.
resource_policy "azurerm_api_management" "clients_use_tls12_or_newer" {
  enforcement_level = "advisory"

  enforce {
    condition = core::alltrue([
      for security in attrs.security :
      security.frontend_ssl30_enabled == false && security.frontend_tls10_enabled == false && security.frontend_tls11_enabled == false
    ])
    error_message = "Set frontend_ssl30_enabled, frontend_tls10_enabled and frontend_tls11_enabled to false in security, so that clients connect with TLS 1.2 or newer."
  }
}

resource_policy "azurerm_api_management" "backends_use_tls12_or_newer" {
  enforcement_level = "advisory"

  enforce {
    condition = core::alltrue([
      for security in attrs.security :
      security.backend_ssl30_enabled == false && security.backend_tls10_enabled == false && security.backend_tls11_enabled == false
    ])
    error_message = "Set backend_ssl30_enabled, backend_tls10_enabled and backend_tls11_enabled to false in security, so that the gateway calls backends with TLS 1.2 or newer."
  }
}

resource_policy "azurerm_api_management" "weak_ciphers_off" {
  enforcement_level = "advisory"

  locals {
    switches = core::flatten([
      for security in attrs.security : [
        security.triple_des_ciphers_enabled,
        security.tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled,
        security.tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled,
        security.tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled,
        security.tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled,
        security.tls_rsa_with_aes128_cbc_sha_ciphers_enabled,
        security.tls_rsa_with_aes128_cbc_sha256_ciphers_enabled,
        security.tls_rsa_with_aes128_gcm_sha256_ciphers_enabled,
        security.tls_rsa_with_aes256_cbc_sha_ciphers_enabled,
        security.tls_rsa_with_aes256_cbc_sha256_ciphers_enabled,
        security.tls_rsa_with_aes256_gcm_sha384_ciphers_enabled,
      ]
    ])
  }

  enforce {
    # Left out of the block, a cipher is off.
    condition     = core::alltrue([for switch in local.switches : switch == false || switch == null])
    error_message = "Set triple_des_ciphers_enabled and every tls_*_ciphers_enabled argument in security to false, so that no connection uses an old, weaker cipher. Ignore this for one that an old client or backend still needs."
  }
}

resource_policy "azurerm_api_management" "direct_management_api_off" {
  enforcement_level = "advisory"

  enforce {
    condition     = core::alltrue([for access in attrs.tenant_access : access.enabled == false])
    error_message = "Set enabled to false in tenant_access (tenant_access_enabled in the Libre DevOps module), because the direct management API bypasses Azure role-based access control and Microsoft has retired it. Ignore this while an old tool still needs that API."
  }
}
