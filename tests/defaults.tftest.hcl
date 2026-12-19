# Plan-time tests with a mocked azurerm provider: no cloud, no credentials. They pin the
# cheap-and-secure defaults (Developer_1, system identity, legacy protocols off), the custom
# domain split, and the input validations.

mock_provider "azurerm" {}

variables {
  resource_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-t"
  location          = "uksouth"
  tags              = { Environment = "test" }

  api_managements = {
    apim-ldo-uks-dev-001 = {
      publisher_name  = "Libre DevOps"
      publisher_email = "craig@craigthacker.dev"
    }

    apim-ldo-uks-dev-002 = {
      publisher_name  = "Libre DevOps"
      publisher_email = "craig@craigthacker.dev"
      http2_enabled   = true
      sign_in_enabled = true

      custom_domain = {
        gateway = [{ host_name = "api.example.test", default_ssl_binding = true }]
      }
    }
  }
}

run "the_defaults_are_cheap_and_secure" {
  command = plan

  assert {
    condition     = azurerm_api_management.this["apim-ldo-uks-dev-001"].sku_name == "Developer_1"
    error_message = "The default sku is Developer_1, the affordable development tier."
  }

  assert {
    condition     = azurerm_api_management.this["apim-ldo-uks-dev-001"].identity[0].type == "SystemAssigned"
    error_message = "A system-assigned identity is on by default."
  }

  assert {
    condition = (
      azurerm_api_management.this["apim-ldo-uks-dev-001"].security[0].frontend_tls10_enabled == false &&
      azurerm_api_management.this["apim-ldo-uks-dev-001"].security[0].triple_des_ciphers_enabled == false
    )
    error_message = "Legacy protocols and weak ciphers are explicitly off by default."
  }

  assert {
    condition     = azurerm_api_management.this["apim-ldo-uks-dev-001"].tenant_access[0].enabled == false
    error_message = "Tenant access (the direct management API) is off by default."
  }

  assert {
    condition     = azurerm_api_management.this["apim-ldo-uks-dev-001"].resource_group_name == "rg-t"
    error_message = "The resource group name parses from the resource id."
  }
}

run "custom_domains_ride_the_standalone_resource" {
  command = plan

  assert {
    condition     = length(azurerm_api_management_custom_domain.this) == 1
    error_message = "Only the instance that sets custom_domain gets the resource."
  }

  assert {
    condition     = azurerm_api_management_custom_domain.this["apim-ldo-uks-dev-002"].gateway[0].host_name == "api.example.test"
    error_message = "The gateway hostname lands on the custom-domain resource."
  }
}

run "identity_none_gives_no_identity_block" {
  command = plan

  variables {
    api_managements = {
      apim-ldo-uks-dev-003 = { publisher_name = "x", publisher_email = "x@example.test", identity = { type = "None" } }
    }
  }

  assert {
    condition     = length(azurerm_api_management.this["apim-ldo-uks-dev-003"].identity) == 0
    error_message = "identity = { type = \"None\" } should leave the instance with no identity block."
  }
}

run "user_assigned_identity_passes_through" {
  command = plan

  variables {
    api_managements = {
      apim-ldo-uks-dev-003 = {
        publisher_name  = "x"
        publisher_email = "x@example.test"
        identity = {
          type         = "SystemAssigned, UserAssigned"
          identity_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-t/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-ldo-uks-tst-001"]
        }
      }
    }
  }

  assert {
    condition     = azurerm_api_management.this["apim-ldo-uks-dev-003"].identity[0].type == "SystemAssigned, UserAssigned" && length(azurerm_api_management.this["apim-ldo-uks-dev-003"].identity[0].identity_ids) == 1
    error_message = "A combined identity type and its identity_ids should pass through."
  }
}

run "rejects_user_assigned_without_identity_ids" {
  command = plan

  variables {
    api_managements = {
      bad = { publisher_name = "x", publisher_email = "x@example.test", identity = { type = "UserAssigned" } }
    }
  }

  expect_failures = [var.api_managements]
}

run "rejects_identity_ids_on_system_assigned" {
  command = plan

  variables {
    api_managements = {
      bad = {
        publisher_name  = "x"
        publisher_email = "x@example.test"
        identity = {
          type         = "SystemAssigned"
          identity_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-t/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-ldo-uks-tst-001"]
        }
      }
    }
  }

  expect_failures = [var.api_managements]
}

run "rejects_a_malformed_sku" {
  command = plan

  variables {
    api_managements = {
      bad = { publisher_name = "x", publisher_email = "x@example.test", sku_name = "Developer" }
    }
  }

  expect_failures = [var.api_managements]
}

run "rejects_vnet_mode_without_a_subnet" {
  command = plan

  variables {
    api_managements = {
      bad = { publisher_name = "x", publisher_email = "x@example.test", virtual_network_type = "Internal" }
    }
  }

  expect_failures = [var.api_managements]
}

run "public_access_can_be_off_with_a_private_endpoint" {
  command = plan

  variables {
    api_managements = {
      apim-ldo-uks-dev-003 = {
        publisher_name                = "Libre DevOps"
        publisher_email               = "craig@craigthacker.dev"
        public_network_access_enabled = false
      }

      apim-ldo-uks-dev-004 = {
        publisher_name                = "Libre DevOps"
        publisher_email               = "craig@craigthacker.dev"
        sku_name                      = "StandardV2_1"
        virtual_network_type          = "External"
        virtual_network_subnet_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-t/providers/Microsoft.Network/virtualNetworks/vnet-t/subnets/snet-t"
        public_network_access_enabled = false
      }
    }
  }

  assert {
    condition = (
      azurerm_api_management.this["apim-ldo-uks-dev-003"].public_network_access_enabled == false &&
      azurerm_api_management.this["apim-ldo-uks-dev-004"].public_network_access_enabled == false
    )
    error_message = "A classic instance without injection, and a v2 instance with any network mode, can turn public access off (a private endpoint is the path in)."
  }
}

run "public_access_defaults_on" {
  command = plan

  assert {
    condition     = azurerm_api_management.this["apim-ldo-uks-dev-001"].public_network_access_enabled == true
    error_message = "Public access defaults on: Azure refuses false when the instance is created."
  }
}

run "rejects_public_access_off_on_consumption" {
  command = plan

  variables {
    api_managements = {
      bad = { publisher_name = "x", publisher_email = "x@example.test", sku_name = "Consumption_0", public_network_access_enabled = false }
    }
  }

  expect_failures = [var.api_managements]
}

run "rejects_public_access_off_on_basic_v2" {
  command = plan

  variables {
    api_managements = {
      bad = { publisher_name = "x", publisher_email = "x@example.test", sku_name = "BasicV2_1", public_network_access_enabled = false }
    }
  }

  expect_failures = [var.api_managements]
}

run "rejects_public_access_off_on_an_injected_classic_instance" {
  command = plan

  variables {
    api_managements = {
      bad = {
        publisher_name                = "x"
        publisher_email               = "x@example.test"
        virtual_network_type          = "Internal"
        virtual_network_subnet_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-t/providers/Microsoft.Network/virtualNetworks/vnet-t/subnets/snet-t"
        public_network_access_enabled = false
      }
    }
  }

  expect_failures = [var.api_managements]
}
