variable "location" {
  description = "Azure region"
  type        = string
  default     = "canadacentral"
}

variable "environment" {
  description = "Deployment environment (dev, test, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "Must be dev, test, or prod."
  }
}

variable "owner" {
  description = "Team or individual responsible for these resources"
  type        = string
}

variable "cost_center" {
  description = "Cost center for billing allocation"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for AKS"
  type        = string
  default     = "1.29"
}

variable "node_count" {
  description = "Number of AKS nodes"
  type        = number
  default     = 2
}

variable "vm_sku" {
  description = "VM size for AKS nodes"
  type        = string
  default     = "Standard_D2ds_v5"
}

variable "admin_group_object_id" {
  description = "Azure AD group object ID for AKS cluster-admin access"
  type        = string
}

variable "tags_extra" {
  description = "Additional tags to merge"
  type        = map(string)
  default     = {}
}
