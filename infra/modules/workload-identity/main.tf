# =============================================================================
# Three separate managed identities — demonstrates least-privilege isolation:
#
#   eso  — External Secrets Operator reads KV secrets to create K8s Secrets
#   csi  — CSI driver mounts KV secrets as files into pods
#   app  — Demo application identity (direct SDK access if needed)
#
# Each gets only "Key Vault Secrets User" (read-only) — not Administrator.
# =============================================================================

locals {
  identities = {
    eso = {
      sa_name      = "external-secrets-sa"
      sa_namespace = "external-secrets"
    }
    csi = {
      sa_name      = "secrets-store-csi-driver"
      sa_namespace = "kube-system"
    }
    app = {
      sa_name      = "secrets-demo-sa"
      sa_namespace = var.k8s_namespace
    }
  }
}

resource "azurerm_user_assigned_identity" "identities" {
  for_each = local.identities

  name                = "${var.prefix}-${each.key}-identity"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_federated_identity_credential" "identities" {
  for_each = local.identities

  name                = "${var.prefix}-${each.key}-fedcred"
  resource_group_name = var.resource_group_name
  parent_id           = azurerm_user_assigned_identity.identities[each.key].id
  issuer              = var.aks_oidc_issuer_url
  subject             = "system:serviceaccount:${each.value.sa_namespace}:${each.value.sa_name}"
  audience            = ["api://AzureADTokenExchange"]
}

# Each identity gets Key Vault Secrets User — read secret values, nothing else
resource "azurerm_role_assignment" "kv_secrets_user" {
  for_each = local.identities

  principal_id         = azurerm_user_assigned_identity.identities[each.key].principal_id
  role_definition_name = "Key Vault Secrets User"
  scope                = var.key_vault_id
}
