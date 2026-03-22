# =============================================================================
# Helm Addons — External Secrets Operator + CSI Azure KV Provider
#
# The CSI Secret Store driver itself is installed via the AKS
# key_vault_secrets_provider addon (managed by Microsoft).
# This module adds:
#   1. External Secrets Operator — pulls KV secrets → K8s Secrets
#   2. Azure KV provider for CSI (if not using AKS addon)
# =============================================================================

# External Secrets Operator
resource "helm_release" "external_secrets" {
  name             = "external-secrets"
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = "0.9.19"
  namespace        = "external-secrets"
  create_namespace = true
  atomic           = true
  wait             = true
  timeout          = 300

  set {
    name  = "installCRDs"
    value = "true"
  }

  # Wire ESO's ServiceAccount to the managed identity via Workload Identity
  set {
    name  = "serviceAccount.annotations.azure\\.workload\\.identity/client-id"
    value = var.eso_client_id
  }

  set {
    name  = "podLabels.azure\\.workload\\.identity/use"
    value = "true"
  }

  # Enable Workload Identity auth in ESO
  set {
    name  = "extraEnv[0].name"
    value = "AZURE_TENANT_ID"
  }

  set {
    name  = "extraEnv[0].value"
    value = var.tenant_id
  }
}
