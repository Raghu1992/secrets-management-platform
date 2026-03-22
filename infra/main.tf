data "azurerm_client_config" "current" {}

resource "random_id" "kv_suffix" {
  byte_length = 3
}

# 1. Resource Group
module "resource_group" {
  source   = "./modules/resource-group"
  name     = "${local.prefix}-rg"
  location = var.location
  tags     = local.mandatory_tags
}

# 2. AKS cluster (OIDC + workload identity + CSI addon enabled)
module "aks" {
  source                = "./modules/aks"
  prefix                = local.prefix
  location              = var.location
  tags                  = local.mandatory_tags
  resource_group_name   = module.resource_group.name
  kubernetes_version    = var.kubernetes_version
  node_count            = var.node_count
  vm_sku                = var.vm_sku
  admin_group_object_id = var.admin_group_object_id
}

# 3. Key Vault (RBAC model, demo secrets pre-populated)
module "key_vault" {
  source              = "./modules/key-vault"
  prefix              = local.prefix
  location            = var.location
  tags                = local.mandatory_tags
  resource_group_name = module.resource_group.name
  kv_suffix           = random_id.kv_suffix.hex
  deployer_object_id  = data.azurerm_client_config.current.object_id
}

# 4. Workload identities (ESO, CSI, app) + federated credentials + KV role assignments
module "workload_identity" {
  source              = "./modules/workload-identity"
  prefix              = local.prefix
  location            = var.location
  tags                = local.mandatory_tags
  resource_group_name = module.resource_group.name
  aks_oidc_issuer_url = module.aks.oidc_issuer_url
  key_vault_id        = module.key_vault.vault_id
  k8s_namespace       = "secrets-demo"
}

# 5. Helm addons — ESO installed via Helm
module "helm_addons" {
  source        = "./modules/helm-addons"
  eso_client_id = module.workload_identity.eso_client_id
  tenant_id     = data.azurerm_client_config.current.tenant_id

  depends_on = [module.aks, module.workload_identity]
}
