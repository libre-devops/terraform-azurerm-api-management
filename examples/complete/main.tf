# Complete call: the maximum surface that a Developer-tier instance can actually apply. Explicit
# secure protocol posture, HTTP/2, developer portal sign-in and sign-up with terms of service,
# tenant access on (its keys stay out of outputs), a notification sender, and a minimum API
# version. Custom domains are the one gated feature: they need a real certificate, so they join
# only when var.custom_domain_host_name is set. Premium-only surface (zones,
# additional_locations) and vnet integration stay off: this example must apply as a disposable CI
# run on the affordable tier. Uses -002 names so it coexists with the minimal stack in one
# self-test run.
locals {
  location  = lookup(var.regions, var.loc, "uksouth")
  rg_name   = "rg-${var.short}-${var.loc}-${terraform.workspace}-002"
  apim_name = "apim-${var.short}-${var.loc}-${terraform.workspace}-002"
}

module "tags" {
  source  = "libre-devops/tags/azurerm"
  version = "~> 4.0"

  cost_centre     = "1888/67"
  owner           = "craig@craigthacker.dev"
  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo
}

module "rg" {
  source  = "libre-devops/rg/azurerm"
  version = "~> 5.0"

  resource_groups = [{ name = local.rg_name, location = local.location, tags = module.tags.tags }]
}

module "api_management" {
  source = "../../"

  resource_group_id = module.rg.ids[local.rg_name]
  location          = local.location
  tags              = module.tags.tags

  api_managements = {
    (local.apim_name) = {
      publisher_name  = "Libre DevOps"
      publisher_email = "craig@craigthacker.dev"

      sku_name                  = "Developer_1"
      notification_sender_email = "apimgmt-noreply@mail.windowsazure.com"
      min_api_version           = "2021-08-01"
      http2_enabled             = true
      tenant_access_enabled     = true
      sign_in_enabled           = true

      sign_up = {
        enabled = true
        terms_of_service = {
          enabled          = true
          consent_required = true
          text             = "Development instance; no service levels are offered or implied."
        }
      }

      # The explicit secure posture the module defaults to anyway, spelled out once.
      security = {
        frontend_tls10_enabled     = false
        frontend_tls11_enabled     = false
        backend_tls10_enabled      = false
        backend_tls11_enabled      = false
        triple_des_ciphers_enabled = false
      }

      custom_domain = var.custom_domain_host_name != null ? {
        gateway = [{
          host_name           = var.custom_domain_host_name
          default_ssl_binding = true
        }]
      } : null
    }
  }
}
