# Architecture

## Component Overview

```
  Azure Key Vault
  ┌─────────────────────────────────────────────┐
  │  db-password  │  api-key  │  app-config     │
  └──────┬────────────────┬────────────────┬────┘
         │                │                │
         │ (Workload      │ (Workload       │ (Workload
         │  Identity)     │  Identity)      │  Identity)
         ▼                ▼                 ▼
  ┌─────────────┐  ┌─────────────────────────────┐
  │     ESO     │  │    CSI Secret Store Driver   │
  │  (identity: │  │    (identity: csi-identity)  │
  │  eso-ident) │  │    AKS addon — built-in      │
  └──────┬──────┘  └──────────────┬───────────────┘
         │                        │
         │ creates/updates        │ mounts as files
         ▼                        ▼
  ┌──────────────┐      ┌─────────────────────────┐
  │ K8s Secret   │      │ /mnt/secrets/            │
  │ "app-secrets"│      │   db-password  (file)    │
  │  db-password │      │   app-config   (file)    │
  │  api-key     │      └───────────┬──────────────┘
  └──────┬───────┘                  │
         │ envFrom                  │ volumeMount
         └──────────────┬───────────┘
                        ▼
              ┌─────────────────┐
              │  Demo App Pod   │
              │                 │
              │ /secrets        │
              │  → ESO method   │
              │  → CSI method   │
              │  → rotation_sync│
              └─────────────────┘
```

## Workload Identity Chain (per component)

Each component has its own managed identity with `Key Vault Secrets User` role:

```
AKS OIDC Issuer URL
    │
    ├── ESO ServiceAccount (external-secrets/external-secrets-sa)
    │     → Federated Credential → eso-identity → KV Secrets User
    │
    ├── CSI ServiceAccount (kube-system/secrets-store-csi-driver)
    │     → Federated Credential → csi-identity → KV Secrets User
    │
    └── App ServiceAccount (secrets-demo/secrets-demo-sa)
          → Federated Credential → app-identity → KV Secrets User
```

No service principals. No client secrets. No credential rotation burden.

## Infrastructure Components

| Component | Purpose |
|-----------|---------|
| AKS cluster | Hosts ESO, CSI driver, and demo app |
| Azure Key Vault | Single source of truth for all secrets |
| ESO (Helm) | Syncs KV secrets to K8s Secrets — env var pattern |
| CSI addon (AKS built-in) | Mounts KV secrets as files — file pattern |
| 3× Managed Identities | Least-privilege per component — no shared credentials |
| 3× Federated Credentials | OIDC binding: K8s ServiceAccount ↔ Azure identity |
