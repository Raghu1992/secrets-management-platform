variable "prefix" { type = string }
variable "location" { type = string }
variable "tags" { type = map(string) }
variable "resource_group_name" { type = string }
variable "kv_suffix" { type = string }

variable "deployer_object_id" {
  description = "Object ID of the deployer (user or service principal) — granted Key Vault Administrator"
  type        = string
}
