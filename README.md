# Secrets Management Platform

[![Terraform Plan](https://github.com/Raghu1992/secrets-management-platform/actions/workflows/terraform-plan.yml/badge.svg)](https://github.com/Raghu1992/secrets-management-platform/actions/workflows/terraform-plan.yml)
[![Security Scan](https://github.com/Raghu1992/secrets-management-platform/actions/workflows/security-scan.yml/badge.svg)](https://github.com/Raghu1992/secrets-management-platform/actions/workflows/security-scan.yml)

Azure Key Vault + External Secrets Operator + CSI Secret Store Driver on AKS. Secrets never appear in code, environment definitions, or container images. Automatic rotation propagation — no pod restarts required for in-flight secret updates.

---

## Secrets Controls

| Control | Implementation |
|---------|---------------|
| No secrets in code | All secrets in Azure Key Vault — zero hardcoded values |
| No secrets in environment definitions | K8s Secrets created dynamically by ESO, not stored in manifests |
| No service principals | Workload Identity (OIDC) for all three components |
| Least-privilege per component | ESO, CSI, and app each have separate managed identities |
| Automatic rotation | ESO refreshes every 1 min; CSI updates files every 2 min, no restart |
| Secrets never in container image | App reads from env vars (ESO) and /mnt/secrets/ (CSI) at runtime |
| K8s RBAC on secrets | PSS restricted namespace; only the app ServiceAccount can access |

---

## Architecture

```
  Azure Key Vault (RBAC model)
       │
       ├── ESO (Workload Identity) ──► K8s Secret ──► env vars in pod
       │   polls every 1 min
       │
       └── CSI Driver (Workload Identity) ──► /mnt/secrets/ files in pod
           polls every 2 min, updates without pod restart
```

Both patterns demonstrated in a single deployment — see `k8s/app/deployment.yaml`.

---

## Both Patterns Explained

| | ESO | CSI |
|--|-----|-----|
| Secret lands in | Kubernetes Secret → env var | File at `/mnt/secrets/` |
| Rotation without restart | No | Yes |
| Visible in K8s API | Yes (Secret object) | No |
| Best for | App startup config, API keys | Rotating creds, TLS certs |

Full comparison: [docs/eso-vs-csi.md](docs/eso-vs-csi.md)

---

## Secret Rotation Demo

```bash
# Rotate db-password in Key Vault
make rotate-secret

# Watch ESO detect the change (within 1 min)
kubectl get externalsecret app-external-secret -n secrets-demo -w

# Verify both methods updated — returns hashes, never raw values
kubectl port-forward svc/secrets-demo 8080:80 -n secrets-demo &
curl http://localhost:8080/secrets | jq '.rotation_sync'
```

Full flow: [docs/rotation-flow.md](docs/rotation-flow.md)

---

## Repository Structure

```
secrets-management-platform/
├── infra/
│   ├── main.tf                        # 5 modules in dependency order
│   └── modules/
│       ├── aks/                       # AKS with OIDC + CSI addon enabled
│       ├── key-vault/                 # Key Vault RBAC model + demo secrets
│       ├── workload-identity/         # 3 identities + federated credentials
│       └── helm-addons/               # ESO installed via Helm
├── k8s/
│   ├── eso/
│   │   ├── cluster-secret-store.yaml  # ClusterSecretStore (cluster-scoped)
│   │   └── external-secret.yaml       # Pulls db-password + api-key → K8s Secret
│   ├── csi/
│   │   └── secret-provider-class.yaml # Mounts db-password + app-config as files
│   └── app/
│       └── deployment.yaml            # Consumes BOTH ESO (envFrom) + CSI (volume)
├── app/
│   ├── main.py                        # /secrets endpoint — hashes, not raw values
│   └── Dockerfile                     # Multi-stage, non-root
└── docs/
    ├── eso-vs-csi.md                  # Side-by-side pattern comparison
    ├── rotation-flow.md               # End-to-end rotation timeline
    └── architecture.md               # Component diagram + identity chain
```

---

## Deploy

```bash
make tf-plan       # Review infrastructure changes
make tf-apply      # Provision AKS + Key Vault + identities + ESO
make k8s-deploy    # Apply all Kubernetes manifests
make k8s-status    # Verify ESO sync and CSI mount status
make demo-logs     # Follow app logs
make rotate-secret # Rotate db-password and observe propagation
```

---

## Skills Demonstrated

`Azure Key Vault` · `External Secrets Operator` · `CSI Secret Store` · `Workload Identity` · `AKS` · `Terraform` · `Helm` · `Secret Rotation` · `Kubernetes` · `OIDC` · `DevSecOps`

---

## Part of Azure DevSecOps Portfolio

| # | Project | Status |
|---|---------|--------|
| 1 | [Azure Landing Zone Factory](https://github.com/Raghu1992/azure-landing-zone-factory) | ✅ Done |
| 2 | [Terraform Module Registry](https://github.com/Raghu1992/terraform-module-registry) | ✅ Done |
| 3 | [Drift Detection Engine](https://github.com/Raghu1992/drift-detection-engine) | ✅ Done |
| 4 | [DevSecOps Pipeline](https://github.com/Raghu1992/devsecops-pipeline) | ✅ Done |
| 5 | [Zero-Trust AKS Cluster](https://github.com/Raghu1992/zero-trust-aks) | ✅ Done |
| **6** | **Secrets Management Platform** | **This repo** |
