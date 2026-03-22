# ESO vs CSI — Choosing the Right Pattern

Both External Secrets Operator and the CSI Secret Store Driver solve the same problem — getting secrets from Key Vault into a pod — but they work differently and have different strengths.

## Side-by-Side Comparison

| Dimension | ESO | CSI Secret Store |
|-----------|-----|-----------------|
| **How secret is consumed** | Kubernetes `Secret` object → `envFrom` or `secretKeyRef` | File mounted at a path inside the pod |
| **Secret visible in K8s API** | Yes — as a `Secret` object (base64 encoded) | No — only visible inside the pod's filesystem |
| **Rotation without pod restart** | No — env vars are set at pod start; requires rolling restart | Yes — CSI re-mounts the file in running pods |
| **Works without a running pod** | Yes — ESO syncs to K8s Secret even if no pods exist | No — secret only materialises when a pod mounts it |
| **Supports `envFrom`** | Yes | Only with `syncSecret.enabled = true` on the driver |
| **Use with Helm charts** | Easy — reference the synced `Secret` in `existingSecret` params | Requires adding a `volumes` + `volumeMounts` block |
| **Audit trail** | Key Vault access logs show ESO service account | Key Vault access logs show CSI identity per pod |
| **Cluster-wide config** | `ClusterSecretStore` serves all namespaces | `SecretProviderClass` is namespace-scoped |

## When to Use ESO

- You need secrets available as **environment variables**
- You need the secret to exist **before any pod starts** (e.g., referenced by a Job)
- You're adopting secrets into **existing Helm charts** without modifying the chart
- You want a single `ClusterSecretStore` managed by a platform team, with per-team `ExternalSecret` objects

## When to Use CSI

- You need secrets to **update in a running pod without restart** (e.g., TLS certificates, rotating DB passwords read on every request)
- You want **minimal footprint in the K8s API** — the secret never appears as a `Secret` object
- You're using a **sidecar or init container** that reads config from files
- You need to mount **multiple versions** of a secret in the same pod

## This Project Uses Both

The demo app in `k8s/app/deployment.yaml` demonstrates both patterns in one pod:

```
Pod: secrets-demo
├── envFrom: app-secrets       ← ESO synced K8s Secret (db-password, api-key)
└── volumeMount: /mnt/secrets/ ← CSI mount (db-password, app-config files)
```

The `/secrets` endpoint shows both are populated and reports their hashes — proving the full chain works end-to-end.
