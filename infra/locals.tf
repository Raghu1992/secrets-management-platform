locals {
  prefix = "smp-${var.environment}"

  mandatory_tags = merge({
    Environment = var.environment
    Owner       = var.owner
    CostCenter  = var.cost_center
    ManagedBy   = "terraform"
    Project     = "secrets-management-platform"
  }, var.tags_extra)
}
