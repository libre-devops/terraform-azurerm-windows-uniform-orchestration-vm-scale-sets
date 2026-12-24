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

# Terraform Azure Windows Uniform Orchestration VM Scale Sets

Uniform-orchestration Windows virtual machine scale sets with Trusted Launch and automatic-update
defaults, the image catalog, Spot capacity, and rolling and automatic OS upgrades first-class.

[![CI](https://github.com/libre-devops/terraform-azurerm-windows-uniform-orchestration-vm-scale-sets/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azurerm-windows-uniform-orchestration-vm-scale-sets/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azurerm-windows-uniform-orchestration-vm-scale-sets?sort=semver&label=release)](https://github.com/libre-devops/terraform-azurerm-windows-uniform-orchestration-vm-scale-sets/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azurerm-windows-uniform-orchestration-vm-scale-sets)](./LICENSE)

---

## Overview

Uniform-orchestration Windows scale sets (`azurerm_windows_virtual_machine_scale_set`) keyed by
name. For Linux use the
[`uniform-linux`](https://github.com/libre-devops/terraform-azurerm-linux-uniform-orchestration-vm-scale-sets)
sibling, and for the flexible orchestration mode (mixed sizes, Spot and Regular in one set) use
[`flexible-orchestration`](https://github.com/libre-devops/terraform-azurerm-flexible-orchestration-vm-scale-sets).

What the module adds over the bare resource:

- **Sensible secure defaults**: Trusted Launch on (secure boot + vTPM; every catalog image is Gen2
  and Trusted Launch capable), automatic updates on (turning them off is a checked opt-out), a
  system-assigned identity (`identity = { type = "None" }` for none), zone-redundant, and managed
  boot diagnostics.
- **The image catalog**: `source_image_simple = "WindowsServer2022AzureEdition"` instead of a
  publisher/offer/sku hunt, marketplace-verified entries. `source_image_reference` and
  `source_image_id` remain first-class.
- **Ergonomics with full coverage**: single NIC and single ip configuration are primary
  automatically; `custom_data` and `user_data` are base64-encoded for you. Spot with
  `spot_restore`, rolling and automatic OS upgrade policies, automatic instance repair, scale-in
  policy, WinRM listeners, unattend content, gallery applications, and Key Vault certificates are
  all exposed.
- **Plan-time truth**: exactly one image source, the Windows 9-character computer name prefix
  limit (including the fallback to the scale set name), Spot-only fields on Spot, rolling policy
  only with Rolling mode, automatic OS upgrades only with a health signal, and unambiguous primary
  NICs are all validated; `check` blocks flag automatic-update and Trusted Launch opt-outs and
  instance repair without a health signal.

The resource group is passed by id and parsed.

## Usage

```hcl
module "windows_vmss" {
  source  = "libre-devops/windows-uniform-orchestration-vm-scale-sets/azurerm"
  version = "~> 5.0"

  resource_group_id = module.rg.ids["rg-ldo-uks-prd-001"]
  location          = "uksouth"
  tags              = module.tags.tags

  scale_sets = {
    "vmssldouksprd001" = {
      sku       = "Standard_D2lds_v6"
      instances = 2

      source_image_simple = "WindowsServer2022AzureEdition"

      admin_username       = "azureadmin"
      admin_password       = var.admin_password
      computer_name_prefix = "prdwin"

      network_interfaces = {
        "nic" = {
          ip_configurations = {
            "internal" = {
              subnet_id                              = module.network.subnet_ids["snet-app-vnet-ldo-uks-prd-001"]
              load_balancer_backend_address_pool_ids = [module.private_lb.backend_pool_ids["lbi-ldo-uks-prd-001/app"]]
            }
          }
        }
      }
    }
  }
}
```

## Upgrading from 5.0.x to 5.1.0

**Identity.** A scale set that leaves `identity` unset still gets a system-assigned identity, so it
plans as it did on 5.0.x. `identity = { type = "None" }` is new and leaves a scale set without an
identity. When `identity` is set, `type` is now required (`identity = {}` no longer means
SystemAssigned, so leave `identity` out instead), `identity_ids` is a list rather than a set, and
the plan checks what the provider or Azure refused at apply: `identity_ids` is required for a
`UserAssigned` type and not allowed for `None` or `SystemAssigned`.

## Upgrading from 4.x

This release needs azurerm `>= 5.0.0, < 6.0.0`. azurerm 5 registers no resource providers by
default, so the calling stack's provider block should list what it needs, for example
`resource_providers_to_register = ["Microsoft.Compute", "Microsoft.Network"]`.

azurerm 5 replaced or renamed five arguments of the Windows scale set that this module exposes, and
the input keys follow them:

| 4.x | 5.x |
|-----|-----|
| `enable_automatic_updates` | `automatic_updates_enabled`, still `true` by default |
| `automatic_os_upgrade_policy.disable_automatic_rollback` (default `false`) | `automatic_os_upgrade_policy.automatic_rollback_enabled` (default `true`): the opposite sense, the same behaviour |
| `automatic_os_upgrade_policy.enable_automatic_os_upgrade` | `automatic_os_upgrade_policy.automatic_os_upgrade_enabled`, still `true` by default |
| `data_disks[*].ultra_ssd_disk_iops_read_write` | `data_disks[*].disk_iops_read_write` |
| `data_disks[*].ultra_ssd_disk_mbps_read_write` | `data_disks[*].disk_mbps_read_write` |

Terraform would normally drop an object key the type does not declare without an error, so a scale
set still setting an old key would quietly lose it. The module therefore still declares the old
keys, only to fail the plan with a message naming the new one when one is set. The network
interface keys were already `accelerated_networking_enabled` and `ip_forwarding_enabled`; they now
reach the provider arguments of the same names.

## Examples

- [`examples/minimal`](./examples/minimal) - one scale set, one instance, catalog image, module
  defaults, generated password.
- [`examples/complete`](./examples/complete) - the full appliable surface: calculated subnets (the
  subnet-calculator module), a set on a private load balancer pool with an Application Health
  extension, automatic instance repair and OS upgrades, a WinRM listener, a scale-in policy,
  termination notification, and a data disk. Spot, rolling upgrades, unattend content, and Key
  Vault certificates are covered by the mocked tests.

## Terraform policy

[`policies`](./policies) holds [Terraform policies](https://developer.hashicorp.com/terraform/policy) for
the resources this module manages. In an HCP Terraform or Terraform Enterprise policy set they check
every plan, whichever module or resource block a resource comes from.

| Policy | Resource | What it asks for |
|--------|----------|------------------|
| `secure_boot_on` | `azurerm_windows_virtual_machine_scale_set` | Set `secure_boot_enabled` to true, so that the instances start only signed boot loaders, kernels and drivers. Ignore this for an image, driver or VM size that does not support it; changing it replaces the scale set. |
| `vtpm_on` | `azurerm_windows_virtual_machine_scale_set` | Set `vtpm_enabled` to true, so that the boot of each instance is measured and can be checked. Ignore this for an image or VM size that does not support it; changing it replaces the scale set. |
| `automatic_updates_on` | `azurerm_windows_virtual_machine_scale_set` | Set `automatic_updates_enabled` to true, or `automatic_os_upgrade_enabled` to true in `automatic_os_upgrade_policy`, so that the instances get security updates without anybody asking. Ignore this if you patch them another way. |

They warn and never stop a run, and the module works the same without them. To use them, copy the
folder at a release tag into the repository behind your policy set, and raise `enforcement_level` on
the ones that should stop a run. They need Terraform 1.17 or later. `just policy` checks them with
[`tfpolicy`](https://developer.hashicorp.com/terraform/policy/install), and the
[Terraform policy standards](https://libredevops.org/docs/documents/terraform-policy-standards) say how
they are written.

## Developing

Local work needs **PowerShell 7+** and **[`just`](https://github.com/casey/just)**, because the recipes
wrap the [LibreDevOpsHelpers](https://www.powershellgallery.com/packages/LibreDevOpsHelpers)
PowerShell module (the same engine the `libre-devops/terraform-azure` action runs in CI). Install
just with `brew install just`, or `uv tool add rust-just` then `uv run just <recipe>`.

Run `just` to list recipes: `just update-ldo-pwsh` (install or force-update LibreDevOpsHelpers from
PSGallery), `just validate`, `just scan` (Trivy only), `just pwsh-analyze` (PSScriptAnalyzer only),
`just plan`, `just apply`, `just destroy`, `just e2e`, `just test`, `just policy` (the Terraform
policies and their tests; needs tfpolicy), and `just docs` (the plan/apply/destroy recipes mirror
the action, including the storage firewall dance; `just e2e` applies an example then always
destroys it, defaulting to `minimal`, so nothing is left running). Releasing is also `just`:
`just increment-release [patch|minor|major]` bumps, tags, and publishes a GitHub release, and the
Terraform Registry picks up the tag.

## Security scan exceptions

This module is scanned with [Trivy](https://github.com/aquasecurity/trivy); HIGH and CRITICAL
findings fail the build. Any waiver is a deliberate, reviewed decision, never a way to quiet a
finding that should be fixed. Waivers live in [`.trivyignore.yaml`](./.trivyignore.yaml) (the
machine-applied source of truth, passed to Trivy with `--ignorefile`) and are mirrored in the table
below so the reason is auditable.

| Trivy ID | Resource | Finding | Justification |
|----------|----------|---------|---------------|
| AVD-AZU-0051 | `examples/complete` network security group | Security group rule allows unrestricted egress to any IP address | The AllowHttpsInternetOutbound rule: first boot downloads from Chocolatey and the PowerShell Gallery through the NAT gateway, and neither has an Azure service tag to narrow the destination to. Explicit so the example does not lean on the built-in AllowInternetOutBound default. The module creates no network security rules. |

To add an exception: add an entry to `.trivyignore.yaml` (`id`, optional `paths` to scope it, and a
`statement` recording why), then add a matching row here. Where the finding is out of this module's
scope, point the justification at the Libre DevOps module that does address it (for example the
private-endpoint module). Both the file and this table are reviewed in the pull request.

## Reference

The Requirements, Providers, Inputs, Outputs, and Resources below are generated by `terraform-docs`.
