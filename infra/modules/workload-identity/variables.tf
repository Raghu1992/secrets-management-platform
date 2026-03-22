variable "prefix" { type = string }
variable "location" { type = string }
variable "tags" { type = map(string) }
variable "resource_group_name" { type = string }
variable "aks_oidc_issuer_url" { type = string }
variable "key_vault_id" { type = string }

variable "k8s_namespace" {
  default = "secrets-demo"
}
