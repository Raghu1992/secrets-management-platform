data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "main" {
  name                = "${var.prefix}-kv-${var.kv_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"
  tags                = var.tags

  # RBAC authorization model (modern approach — replaces legacy access policies)
  enable_rbac_authorization  = true
  soft_delete_retention_days = 7
  purge_protection_enabled   = false  # Disabled for demo teardown convenience

  network_acls {
    default_action = "Allow"  # Simplified for demo — restrict to VNet in production
    bypass         = "AzureServices"
  }
}

# Deployer gets Administrator role to create/manage secrets via Terraform and CLI
resource "azurerm_role_assignment" "deployer_admin" {
  principal_id         = var.deployer_object_id
  role_definition_name = "Key Vault Administrator"
  scope                = azurerm_key_vault.main.id
}

# Demo secrets — represent real workload credentials
resource "azurerm_key_vault_secret" "db_password" {
  name         = "db-password"
  value        = "Demo-DB-P@ssw0rd-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  key_vault_id = azurerm_key_vault.main.id
  tags         = merge(var.tags, { rotation-enabled = "true" })

  depends_on = [azurerm_role_assignment.deployer_admin]

  lifecycle {
    ignore_changes = [value]  # Managed externally after initial creation
  }
}

resource "azurerm_key_vault_secret" "api_key" {
  name         = "api-key"
  value        = "demo-api-key-replace-in-production"
  key_vault_id = azurerm_key_vault.main.id
  tags         = var.tags

  depends_on = [azurerm_role_assignment.deployer_admin]
}

resource "azurerm_key_vault_secret" "app_config" {
  name         = "app-config"
  value        = "{\"debug\": false, \"log_level\": \"info\", \"version\": \"1.0.0\"}"
  key_vault_id = azurerm_key_vault.main.id
  tags         = var.tags

  depends_on = [azurerm_role_assignment.deployer_admin]
}
