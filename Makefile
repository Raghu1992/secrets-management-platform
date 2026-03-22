.PHONY: help tf-init tf-fmt tf-validate tf-plan tf-apply tf-destroy k8s-deploy k8s-status demo-logs rotate-secret scan-iac

TF_DIR  := infra/
TF_VARS := -var="environment=dev" -var="owner=local" -var="cost_center=engineering" -var="admin_group_object_id=00000000-0000-0000-0000-000000000000"

# Populate from terraform output after apply
KEY_VAULT_NAME ?= $(shell cd $(TF_DIR) && terraform output -raw key_vault_name 2>/dev/null)

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

tf-init: ## Terraform init (local backend)
	cd $(TF_DIR) && terraform init -backend=false

tf-fmt: ## Check Terraform formatting
	cd $(TF_DIR) && terraform fmt -check -recursive

tf-validate: tf-init ## Validate Terraform
	cd $(TF_DIR) && terraform validate

tf-plan: tf-init ## Run terraform plan
	cd $(TF_DIR) && terraform plan $(TF_VARS) -out=tfplan.binary

tf-apply: ## Apply Terraform plan
	cd $(TF_DIR) && terraform apply tfplan.binary

tf-destroy: ## Destroy all resources
	cd $(TF_DIR) && terraform destroy $(TF_VARS)

k8s-deploy: ## Apply Kubernetes manifests
	kubectl apply -k k8s/app/

k8s-status: ## Show secrets-demo namespace status
	@echo "==> Pods"
	kubectl get pods -n secrets-demo
	@echo "==> ExternalSecret sync status"
	kubectl get externalsecret -n secrets-demo
	@echo "==> Kubernetes Secrets"
	kubectl get secret -n secrets-demo
	@echo "==> SecretProviderClass"
	kubectl get secretproviderclass -n secrets-demo

demo-logs: ## Follow demo app logs
	kubectl logs -n secrets-demo -l app=secrets-demo --follow

rotate-secret: ## Rotate db-password in Key Vault (triggers ESO + CSI updates)
	@echo "==> Rotating db-password in Key Vault: $(KEY_VAULT_NAME)"
	az keyvault secret set \
	  --vault-name $(KEY_VAULT_NAME) \
	  --name db-password \
	  --value "Rotated-P@ssw0rd-$$(date +%Y%m%d%H%M%S)"
	@echo "==> Done. ESO will update within 1 min, CSI within 2 min."
	@echo "==> Watch: kubectl get externalsecret -n secrets-demo -w"

scan-iac: ## Run Checkov + tfsec
	@docker run --rm -v $(PWD)/$(TF_DIR):/tf bridgecrew/checkov:latest --directory /tf --framework terraform
	@docker run --rm -v $(PWD)/$(TF_DIR):/tf aquasec/tfsec:latest --minimum-severity HIGH /tf
