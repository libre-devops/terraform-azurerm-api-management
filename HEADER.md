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

# Terraform AzureRM API Management

Azure API Management instances with cheap-and-secure defaults: **Developer_1 unless you say
otherwise** (every capability, development pricing, no SLA), a system-assigned identity on by
default, legacy protocols and weak ciphers explicitly off, and tenant access (the direct
management API) off until asked for. The first layer of the estate's MCP gateway architecture:
the instance this module creates is what fronts MCP servers and REST-as-MCP tools.

[![CI](https://github.com/libre-devops/terraform-azurerm-api-management/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azurerm-api-management/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azurerm-api-management?sort=semver&label=release)](https://github.com/libre-devops/terraform-azurerm-api-management/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azurerm-api-management)](./LICENSE)

---

## Design decisions worth knowing

- **One way to do custom hostnames.** Domains ride the standalone custom-domain resource (the
  `custom_domain` object), never the service's `hostname_configuration` block, which is
  deliberately not exposed: the standalone resource changes domains without a full service
  update, and two ways to say the same thing is how drift arguments start.
- **The security posture is explicit.** The `security` block is always emitted with every legacy
  protocol and weak cipher off by default, so the secure state is visible in plan and state
  rather than implied by an absent block.
- **Instances key by name** in a map, with the placement arguments (`resource_group_id`,
  `location`, `tags`) at module level per the estate convention; the resource group name parses
  from its id.
- **Premium surface is present but not defaulted**: `zones` and `additional_locations` type-check
  and pass through, they just cost money this module refuses to imply.

## Cost and lifecycle notes

- Developer tier bills by the hour at development rates and carries no SLA; it is the right tier
  for everything short of production, and it is this module's default on purpose.
- An APIM create takes 30 to 45 minutes; plan CI accordingly (the self-test here is an
  hour-scale run by nature). Deletes soft-delete the name: the examples' provider features set
  `purge_soft_delete_on_destroy = true` so repeated apply-destroy cycles do not collide.
- The instance's `public_ip_addresses` output is what firewalled backends allow-list; an advisory
  check warns when public access is disabled without vnet integration, which locks everything
  out.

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

## Security scan exceptions

CI runs a trivy config scan that gates on HIGH and CRITICAL findings. Waivers live in
`.trivyignore.yaml`, and every waiver is recorded here. There are currently none.

| ID | Where | Justification |
| --- | --- | --- |
