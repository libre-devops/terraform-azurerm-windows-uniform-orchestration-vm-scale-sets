# The secure defaults of this module's Windows scale sets. In an HCP Terraform or Terraform Enterprise
# policy set they check every azurerm_windows_virtual_machine_scale_set in a plan, whichever module or
# resource block it comes from.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_windows_virtual_machine_scale_set" "secure_boot_on" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.secure_boot_enabled == true
    error_message = "Set secure_boot_enabled to true, so that the instances start only signed boot loaders, kernels and drivers. Ignore this for an image, driver or VM size that does not support it; changing it replaces the scale set."
  }
}

resource_policy "azurerm_windows_virtual_machine_scale_set" "vtpm_on" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.vtpm_enabled == true
    error_message = "Set vtpm_enabled to true, so that the boot of each instance is measured and can be checked. Ignore this for an image or VM size that does not support it; changing it replaces the scale set."
  }
}

resource_policy "azurerm_windows_virtual_machine_scale_set" "automatic_updates_on" {
  enforcement_level = "advisory"

  locals {
    # Azure wants automatic updates off when it upgrades the OS image itself.
    image_upgrades_on = core::anytrue([for policy in attrs.automatic_os_upgrade_policy : policy.automatic_os_upgrade_enabled == true])
  }

  enforce {
    condition     = core::anytrue([attrs.automatic_updates_enabled == true, local.image_upgrades_on])
    error_message = "Set automatic_updates_enabled to true, or automatic_os_upgrade_enabled to true in automatic_os_upgrade_policy, so that the instances get security updates without anybody asking. Ignore this if you patch them another way."
  }
}
