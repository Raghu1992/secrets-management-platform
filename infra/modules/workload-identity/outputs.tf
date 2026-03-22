output "eso_client_id" {
  value       = azurerm_user_assigned_identity.identities["eso"].client_id
  description = "Annotate on the ESO ServiceAccount in external-secrets namespace"
}

output "csi_client_id" {
  value       = azurerm_user_assigned_identity.identities["csi"].client_id
  description = "Set in SecretProviderClass clientID parameter"
}

output "app_client_id" {
  value       = azurerm_user_assigned_identity.identities["app"].client_id
  description = "Annotate on the demo app ServiceAccount"
}
