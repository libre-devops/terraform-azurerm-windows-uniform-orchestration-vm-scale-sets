policytest {
  targets = ["windows_uniform_orchestration_vm_scale_sets.policy.hcl"]
}

# What the module builds when only the required inputs are given.
resource "azurerm_windows_virtual_machine_scale_set" "module_defaults" {
  attrs = {
    secure_boot_enabled         = true
    vtpm_enabled                = true
    automatic_updates_enabled   = true
    automatic_os_upgrade_policy = []
  }
}

# Azure replaces the OS disk with each new image, so Windows Update is off.
resource "azurerm_windows_virtual_machine_scale_set" "image_upgrades" {
  attrs = {
    secure_boot_enabled         = true
    vtpm_enabled                = true
    automatic_updates_enabled   = false
    automatic_os_upgrade_policy = [{ automatic_os_upgrade_enabled = true }]
  }
}

resource "azurerm_windows_virtual_machine_scale_set" "secure_boot_off" {
  expect_failure = true
  attrs = {
    secure_boot_enabled         = false
    vtpm_enabled                = true
    automatic_updates_enabled   = true
    automatic_os_upgrade_policy = []
  }
}

# azurerm does not ask Azure for secure boot when it is not set.
resource "azurerm_windows_virtual_machine_scale_set" "secure_boot_not_set" {
  expect_failure = true
  attrs = {
    secure_boot_enabled         = null
    vtpm_enabled                = true
    automatic_updates_enabled   = true
    automatic_os_upgrade_policy = []
  }
}

resource "azurerm_windows_virtual_machine_scale_set" "vtpm_off" {
  expect_failure = true
  attrs = {
    secure_boot_enabled         = true
    vtpm_enabled                = false
    automatic_updates_enabled   = true
    automatic_os_upgrade_policy = []
  }
}

# The same goes for the vTPM.
resource "azurerm_windows_virtual_machine_scale_set" "vtpm_not_set" {
  expect_failure = true
  attrs = {
    secure_boot_enabled         = true
    vtpm_enabled                = null
    automatic_updates_enabled   = true
    automatic_os_upgrade_policy = []
  }
}

resource "azurerm_windows_virtual_machine_scale_set" "never_updated" {
  expect_failure = true
  attrs = {
    secure_boot_enabled         = true
    vtpm_enabled                = true
    automatic_updates_enabled   = false
    automatic_os_upgrade_policy = []
  }
}

# A policy block with the upgrades off updates nothing.
resource "azurerm_windows_virtual_machine_scale_set" "image_upgrades_off" {
  expect_failure = true
  attrs = {
    secure_boot_enabled         = true
    vtpm_enabled                = true
    automatic_updates_enabled   = false
    automatic_os_upgrade_policy = [{ automatic_os_upgrade_enabled = false }]
  }
}
