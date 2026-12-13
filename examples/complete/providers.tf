provider "azurerm" {
  features {}

  # azurerm 5 registers no resource providers by default, so name the ones this example needs: the
  # scale set and its disks, and the network, public IP, NAT gateway, NSG and load balancer.
  resource_providers_to_register = [
    "Microsoft.Compute",
    "Microsoft.Network",
  ]

  storage_use_azuread = true
  use_oidc            = true
}
