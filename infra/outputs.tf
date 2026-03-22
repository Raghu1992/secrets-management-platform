output "aks_cluster_name" { value = module.aks.cluster_name }
output "aks_oidc_issuer_url" { value = module.aks.oidc_issuer_url }
output "key_vault_uri" { value = module.key_vault.vault_uri }
output "key_vault_name" { value = module.key_vault.vault_name }

output "eso_client_id" {
  value       = module.workload_identity.eso_client_id
  description = "Set in ClusterSecretStore — ESO identity"
}

output "csi_client_id" {
  value       = module.workload_identity.csi_client_id
  description = "Set in SecretProviderClass clientID"
}

output "app_client_id" {
  value       = module.workload_identity.app_client_id
  description = "Annotate on demo app ServiceAccount"
}

output "kubeconfig_command" {
  value = "az aks get-credentials --resource-group ${module.resource_group.name} --name ${module.aks.cluster_name} --overwrite-existing"
}
