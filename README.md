<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform Azure API Management

Azure API Management instances as a map, Developer_1 by default, with a system-assigned identity,
legacy protocols and weak ciphers off, and tenant access off.

[![CI](https://github.com/libre-devops/terraform-azurerm-api-management/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azurerm-api-management/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azurerm-api-management?sort=semver&label=release)](https://github.com/libre-devops/terraform-azurerm-api-management/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azurerm-api-management)](./LICENSE)

---

## Overview

Azure API Management instances with low-cost, secure defaults: **Developer_1 unless you say
otherwise** (every capability, development pricing, no SLA), legacy protocols and weak ciphers
explicitly off, and tenant access (the direct management API) off until asked for. An instance
from this module is what fronts MCP servers and REST-as-MCP tools in the libre-devops MCP gateway
modules.

**Identity** is system-assigned unless `identity` is set. `identity = { type = "None" }` leaves an
instance without one; `UserAssigned` and `"SystemAssigned, UserAssigned"` take `identity_ids`.
`identity_principal_ids` maps each instance to its system-assigned principal id. A custom domain
whose certificate comes from Key Vault needs an identity that can read it.

## Design decisions worth knowing

- **One way to do custom hostnames.** Domains ride the standalone custom-domain resource (the
  `custom_domain` object), never the service's `hostname_configuration` block, which is
  deliberately not exposed: the standalone resource changes domains without a full service
  update, and two ways to say the same thing is how drift arguments start.
- **The security posture is explicit.** The `security` block is always emitted with every legacy
  protocol and weak cipher off by default, so the secure state is visible in plan and state
  rather than implied by an absent block.
- **Instances key by name** in a map, with the placement arguments (`resource_group_id`,
  `location`, `tags`) at module level per the libre-devops convention; the resource group name parses
  from its id.
- **Premium surface is present but not defaulted**: `zones` and `additional_locations` type-check
  and pass through, they just cost money this module refuses to imply.

## Cost and lifecycle notes

- Developer tier bills by the hour at development rates and carries no SLA; it is the right tier
  for everything short of production, and it is this module's default on purpose.
- An APIM create takes 30 to 45 minutes; plan CI accordingly (the self-test here is an
  hour-scale run by nature). Deletes soft-delete the name: the examples' provider features set
  `purge_soft_delete_on_destroy = true` so repeated apply-destroy cycles do not collide.
- The instance's `public_ip_addresses` output is what firewalled backends allow-list.

## Private access

There are two private paths to an instance, and they do not mix on the classic tiers:

- **Virtual network injection** (`virtual_network_type = "Internal"` with
  `virtual_network_subnet_id`, Developer and Premium): the gateway gets a private address in your
  subnet. Public network access stays enabled; Azure does not let an injected classic instance turn
  it off, and the module refuses that combination at plan.
- **A private endpoint** on the gateway sub-resource (Developer, Basic, Standard, Premium,
  StandardV2, PremiumV2), created with the private-endpoint module. Only with one connected can
  `public_network_access_enabled = false` lock the gateway to private traffic. Consumption and
  BasicV2 have no private endpoints, so the module refuses `false` on them too.

Azure refuses `public_network_access_enabled = false` when the instance is created, and
Terraform cannot tell a create from an update, so the module cannot catch this at plan. Create the
instance with the default `true`, connect the private endpoint, then set `false` in a later apply,
for example:

```hcl
public_network_access_enabled = !var.private_endpoint_connected
```

## Upgrading from 5.1.x to 5.2.0

The identity takes the same input shape as every other libre-devops module. The default does not
change: an instance that leaves `identity` unset keeps its system-assigned identity, and the plan
shows no change to it.

- `identity = { type = "None" }` is new and leaves an instance with no identity.
- `identity.type` is now required when `identity` is set, so `identity = {}`, which meant
  SystemAssigned in 5.1.x, is now refused: leave `identity` unset instead.
- 5.2.0 checks at plan time that `identity_ids` is set for a `UserAssigned` type and only then.

## Upgrading from 4.x

Version 5 of this module requires azurerm `>= 5.0.0, < 6.0.0`. No input is renamed or removed, so a
4.x call works unchanged. azurerm 5 removed the deprecated `enable_*` protocol and security flags
and every `key_vault_id` hostname argument from `azurerm_api_management` and
`azurerm_api_management_custom_domain`; the module already set their replacements
(`http2_enabled`, the `*_enabled` security flags and `key_vault_certificate_id`) and never exposed
the old names.

azurerm 5 also registers no resource providers by default. The subscription needs
`Microsoft.ApiManagement` registered; list it in the provider's `resource_providers_to_register`, as
the examples do.

## Terraform policy

[`policies`](./policies) holds [Terraform policies](https://developer.hashicorp.com/terraform/policy) for
the resources this module manages. In an HCP Terraform or Terraform Enterprise policy set they check
every plan, whichever module or resource block a resource comes from.

| Policy | Resource | What it asks for |
|--------|----------|------------------|
| `clients_use_tls12_or_newer` | `azurerm_api_management` | Set `frontend_ssl30_enabled`, `frontend_tls10_enabled` and `frontend_tls11_enabled` to false in security, so that clients connect with TLS 1.2 or newer. |
| `backends_use_tls12_or_newer` | `azurerm_api_management` | Set `backend_ssl30_enabled`, `backend_tls10_enabled` and `backend_tls11_enabled` to false in security, so that the gateway calls backends with TLS 1.2 or newer. |
| `weak_ciphers_off` | `azurerm_api_management` | Set `triple_des_ciphers_enabled` and every `tls_*_ciphers_enabled` argument in security to false, so that no connection uses an old, weaker cipher. Ignore this for one that an old client or backend still needs. |
| `direct_management_api_off` | `azurerm_api_management` | Set enabled to false in `tenant_access` (`tenant_access_enabled` in the Libre DevOps module), because the direct management API bypasses Azure role-based access control and Microsoft has retired it. Ignore this while an old tool still needs that API. |

They warn and never stop a run, and the module works the same without them. To use them, copy the
folder at a release tag into the repository behind your policy set, and raise `enforcement_level` on
the ones that should stop a run. They need Terraform 1.17 or later. `just policy` checks them with
[`tfpolicy`](https://developer.hashicorp.com/terraform/policy/install), and the
[Terraform policy standards](https://libredevops.org/docs/documents/terraform-policy-standards) say how
they are written.

## Security scan exceptions

CI runs a trivy config scan that gates on HIGH and CRITICAL findings. Waivers live in
`.trivyignore.yaml`, and every waiver is recorded here. There are currently none.

| ID | Where | Justification |
| --- | --- | --- |

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | 5.16.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_api_management.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management) | resource |
| [azurerm_api_management_custom_domain.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_custom_domain) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_managements"></a> [api\_managements](#input\_api\_managements) | API Management instances to create, keyed by instance name. The full azurerm\_api\_management<br/>surface, typed, with secure-and-cheap defaults: sku\_name defaults to Developer\_1 (the no-SLA<br/>development tier; every paid capability, none of the production cost), a system-assigned identity<br/>is on by default (identity = { type = "None" } for none; UserAssigned and<br/>"SystemAssigned, UserAssigned" take identity\_ids), tenant access (the direct management API) is off by default, and the security<br/>object's legacy protocol and cipher toggles all default off.<br/><br/>Custom hostnames are managed through the custom\_domain object (the standalone custom-domain<br/>resource, which updates domains without a full service update); the service-level<br/>hostname\_configuration block is deliberately not exposed, so there is exactly one way to do it.<br/><br/>sign\_up, when enabled, requires its terms\_of\_service. delegation carries the portal sign-in and<br/>subscription delegation endpoints. additional\_locations and zones only mean anything on Premium.<br/><br/>public\_network\_access\_enabled = false makes the gateway reachable only through a private endpoint<br/>(gateway sub-resource; this module creates none, use the private-endpoint module). Azure accepts it<br/>only on an existing instance that already has a private endpoint connected, so it must be true<br/>when the instance is created: create with true, connect the endpoint, then set false. Tiers<br/>without private endpoints (Consumption, BasicV2) and classic tiers injected into a virtual network<br/>cannot disable it at all, and are refused at plan. | <pre>map(object({<br/>    publisher_name  = string<br/>    publisher_email = string<br/><br/>    sku_name = optional(string, "Developer_1")<br/><br/>    notification_sender_email     = optional(string)<br/>    min_api_version               = optional(string)<br/>    client_certificate_enabled    = optional(bool)<br/>    gateway_disabled              = optional(bool, false)<br/>    public_ip_address_id          = optional(string)<br/>    public_network_access_enabled = optional(bool, true)<br/>    virtual_network_type          = optional(string, "None")<br/>    virtual_network_subnet_id     = optional(string)<br/>    zones                         = optional(list(string))<br/>    http2_enabled                 = optional(bool, false)<br/>    tenant_access_enabled         = optional(bool, false)<br/>    sign_in_enabled               = optional(bool)<br/><br/>    # Identity. Unset means SystemAssigned; type "None" means no identity.<br/>    identity = optional(object({<br/>      type         = string<br/>      identity_ids = optional(list(string))<br/>    }))<br/><br/>    security = optional(object({<br/>      backend_ssl30_enabled                               = optional(bool, false)<br/>      backend_tls10_enabled                               = optional(bool, false)<br/>      backend_tls11_enabled                               = optional(bool, false)<br/>      frontend_ssl30_enabled                              = optional(bool, false)<br/>      frontend_tls10_enabled                              = optional(bool, false)<br/>      frontend_tls11_enabled                              = optional(bool, false)<br/>      triple_des_ciphers_enabled                          = optional(bool, false)<br/>      tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled = optional(bool, false)<br/>      tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled = optional(bool, false)<br/>      tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled   = optional(bool, false)<br/>      tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled   = optional(bool, false)<br/>      tls_rsa_with_aes128_cbc_sha256_ciphers_enabled      = optional(bool, false)<br/>      tls_rsa_with_aes128_cbc_sha_ciphers_enabled         = optional(bool, false)<br/>      tls_rsa_with_aes128_gcm_sha256_ciphers_enabled      = optional(bool, false)<br/>      tls_rsa_with_aes256_gcm_sha384_ciphers_enabled      = optional(bool, false)<br/>      tls_rsa_with_aes256_cbc_sha256_ciphers_enabled      = optional(bool, false)<br/>      tls_rsa_with_aes256_cbc_sha_ciphers_enabled         = optional(bool, false)<br/>    }), {})<br/><br/>    sign_up = optional(object({<br/>      enabled = bool<br/>      terms_of_service = object({<br/>        enabled          = bool<br/>        consent_required = bool<br/>        text             = optional(string)<br/>      })<br/>    }))<br/><br/>    delegation = optional(object({<br/>      subscriptions_enabled     = optional(bool, false)<br/>      user_registration_enabled = optional(bool, false)<br/>      url                       = optional(string)<br/>      validation_key            = optional(string)<br/>    }))<br/><br/>    certificates = optional(list(object({<br/>      encoded_certificate  = string<br/>      store_name           = string<br/>      certificate_password = optional(string)<br/>    })), [])<br/><br/>    additional_locations = optional(list(object({<br/>      location                  = string<br/>      capacity                  = optional(number)<br/>      zones                     = optional(list(string))<br/>      public_ip_address_id      = optional(string)<br/>      gateway_disabled          = optional(bool)<br/>      virtual_network_subnet_id = optional(string)<br/>    })), [])<br/><br/>    custom_domain = optional(object({<br/>      gateway = optional(list(object({<br/>        host_name                       = string<br/>        certificate                     = optional(string)<br/>        certificate_password            = optional(string)<br/>        key_vault_certificate_id        = optional(string)<br/>        negotiate_client_certificate    = optional(bool)<br/>        ssl_keyvault_identity_client_id = optional(string)<br/>        default_ssl_binding             = optional(bool)<br/>      })), [])<br/>      management = optional(list(object({<br/>        host_name                       = string<br/>        certificate                     = optional(string)<br/>        certificate_password            = optional(string)<br/>        key_vault_certificate_id        = optional(string)<br/>        negotiate_client_certificate    = optional(bool)<br/>        ssl_keyvault_identity_client_id = optional(string)<br/>      })), [])<br/>      portal = optional(list(object({<br/>        host_name                       = string<br/>        certificate                     = optional(string)<br/>        certificate_password            = optional(string)<br/>        key_vault_certificate_id        = optional(string)<br/>        negotiate_client_certificate    = optional(bool)<br/>        ssl_keyvault_identity_client_id = optional(string)<br/>      })), [])<br/>      developer_portal = optional(list(object({<br/>        host_name                       = string<br/>        certificate                     = optional(string)<br/>        certificate_password            = optional(string)<br/>        key_vault_certificate_id        = optional(string)<br/>        negotiate_client_certificate    = optional(bool)<br/>        ssl_keyvault_identity_client_id = optional(string)<br/>      })), [])<br/>      scm = optional(list(object({<br/>        host_name                       = string<br/>        certificate                     = optional(string)<br/>        certificate_password            = optional(string)<br/>        key_vault_certificate_id        = optional(string)<br/>        negotiate_client_certificate    = optional(bool)<br/>        ssl_keyvault_identity_client_id = optional(string)<br/>      })), [])<br/>    }))<br/>  }))</pre> | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | The location the API Management instances are deployed to. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | Resource id of the resource group to deploy into; the name is parsed from it, per the estate's pass-ids principle. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every instance. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_custom_domain_ids"></a> [custom\_domain\_ids](#output\_custom\_domain\_ids) | Map of instance name to its custom-domain resource id, for instances that set one. |
| <a name="output_developer_portal_urls"></a> [developer\_portal\_urls](#output\_developer\_portal\_urls) | Map of instance name to its developer portal URL. |
| <a name="output_gateway_regional_urls"></a> [gateway\_regional\_urls](#output\_gateway\_regional\_urls) | Map of instance name to its regional gateway URL. |
| <a name="output_gateway_urls"></a> [gateway\_urls](#output\_gateway\_urls) | Map of instance name to its gateway base URL; MCP servers exposed through the instance live under it. |
| <a name="output_identity_principal_ids"></a> [identity\_principal\_ids](#output\_identity\_principal\_ids) | Map of instance name to the system-assigned identity's principal id (null where it has none: identity None or UserAssigned only). |
| <a name="output_ids"></a> [ids](#output\_ids) | Map of instance name to resource id. |
| <a name="output_ids_zipmap"></a> [ids\_zipmap](#output\_ids\_zipmap) | Map of instance name to {name, id} for easy composition. |
| <a name="output_management_api_urls"></a> [management\_api\_urls](#output\_management\_api\_urls) | Map of instance name to its management API URL. |
| <a name="output_portal_urls"></a> [portal\_urls](#output\_portal\_urls) | Map of instance name to its legacy publisher portal URL. |
| <a name="output_private_ip_addresses"></a> [private\_ip\_addresses](#output\_private\_ip\_addresses) | Map of instance name to its private IP addresses (vnet-integrated instances). |
| <a name="output_public_ip_addresses"></a> [public\_ip\_addresses](#output\_public\_ip\_addresses) | Map of instance name to its public IP addresses; the source addresses to allow-list on firewalled backends. |
| <a name="output_scm_urls"></a> [scm\_urls](#output\_scm\_urls) | Map of instance name to its SCM URL. |
<!-- END_TF_DOCS -->
