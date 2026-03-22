terraform {
  backend "azurerm" {
    # terraform init \
    #   -backend-config="resource_group_name=tfstate-rg" \
    #   -backend-config="storage_account_name=tfstateXXXXXX" \
    #   -backend-config="container_name=tfstate" \
    #   -backend-config="key=secrets-management-platform/terraform.tfstate"
  }
}
