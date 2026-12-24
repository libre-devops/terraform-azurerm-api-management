policytest {
  targets = ["api_management.policy.hcl"]
}

locals {
  # Every old protocol and weak cipher off, which is the module's default.
  security = {
    frontend_ssl30_enabled                              = false
    frontend_tls10_enabled                              = false
    frontend_tls11_enabled                              = false
    backend_ssl30_enabled                               = false
    backend_tls10_enabled                               = false
    backend_tls11_enabled                               = false
    triple_des_ciphers_enabled                          = false
    tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled = false
    tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled = false
    tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled   = false
    tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled   = false
    tls_rsa_with_aes128_cbc_sha_ciphers_enabled         = false
    tls_rsa_with_aes128_cbc_sha256_ciphers_enabled      = false
    tls_rsa_with_aes128_gcm_sha256_ciphers_enabled      = false
    tls_rsa_with_aes256_cbc_sha_ciphers_enabled         = false
    tls_rsa_with_aes256_cbc_sha256_ciphers_enabled      = false
    tls_rsa_with_aes256_gcm_sha384_ciphers_enabled      = false
  }
}

# What the module builds when only the required inputs are given.
resource "azurerm_api_management" "module_defaults" {
  attrs = {
    security      = [local.security]
    tenant_access = [{ enabled = false }]
  }
}

# With no blocks at all, the old protocols, the weak ciphers and the direct management API are off.
resource "azurerm_api_management" "no_blocks" {
  attrs = {
    security      = []
    tenant_access = []
  }
}

resource "azurerm_api_management" "triple_des_not_set" {
  attrs = {
    security      = [{ for name, value in local.security : name => name == "triple_des_ciphers_enabled" ? null : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "direct_management_api_on" {
  expect_failure = true
  attrs = {
    security      = [local.security]
    tenant_access = [{ enabled = true }]
  }
}

# Each mock below turns one switch on and leaves the rest off.
resource "azurerm_api_management" "frontend_ssl30_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "frontend_ssl30_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "frontend_tls10_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "frontend_tls10_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "frontend_tls11_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "frontend_tls11_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "backend_ssl30_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "backend_ssl30_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "backend_tls10_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "backend_tls10_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "backend_tls11_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "backend_tls11_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "triple_des_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "triple_des_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_ecdhe_ecdsa_with_aes128_cbc_sha_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_ecdhe_ecdsa_with_aes256_cbc_sha_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_ecdhe_rsa_with_aes128_cbc_sha_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_ecdhe_rsa_with_aes256_cbc_sha_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_rsa_with_aes128_cbc_sha_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_rsa_with_aes128_cbc_sha_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_rsa_with_aes128_cbc_sha256_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_rsa_with_aes128_cbc_sha256_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_rsa_with_aes128_gcm_sha256_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_rsa_with_aes128_gcm_sha256_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_rsa_with_aes256_cbc_sha_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_rsa_with_aes256_cbc_sha_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_rsa_with_aes256_cbc_sha256_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_rsa_with_aes256_cbc_sha256_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}

resource "azurerm_api_management" "tls_rsa_with_aes256_gcm_sha384_on" {
  expect_failure = true
  attrs = {
    security      = [{ for name, value in local.security : name => name == "tls_rsa_with_aes256_gcm_sha384_ciphers_enabled" ? true : value }]
    tenant_access = [{ enabled = false }]
  }
}
