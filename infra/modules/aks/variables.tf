variable "prefix" { type = string }
variable "location" { type = string }
variable "tags" { type = map(string) }
variable "resource_group_name" { type = string }
variable "kubernetes_version" { type = string }
variable "node_count" { type = number }
variable "vm_sku" { type = string }
variable "admin_group_object_id" { type = string }
