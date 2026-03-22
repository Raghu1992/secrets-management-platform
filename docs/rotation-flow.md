# Secret Rotation Flow

What happens end-to-end when you rotate a secret in Key Vault.

## Trigger Rotation

```bash
# Via Makefile
make rotate-secret

# Or directly
az keyvault secret set \
  --vault-name <vault-name> \
  --name db-password \
  --value "NewValue-$(date +%Y%m%d%H%M%S)"
```

## Propagation Timeline

```
t=0:00  Secret updated in Azure Key Vault (new version created)
          │
          ├── ESO polls Key Vault (refreshInterval: 1m)
          │     t=0:01 ESO detects new version
          │     t=0:01 ESO updates Kubernetes Secret "app-secrets"
          │     t=0:01 NEW env var value available to pods on NEXT restart
          │            (existing pods still have the old value in memory)
          │
          └── CSI driver polls Key Vault (rotationPollInterval: 2m)
                t=0:02 CSI detects new version
                t=0:02 CSI re-mounts file at /mnt/secrets/db-password
                t=0:02 Running pods see updated file IMMEDIATELY (no restart)
```

## Verify Rotation

```bash
# Watch ESO sync status
kubectl get externalsecret app-external-secret -n secrets-demo -w

# Check K8s Secret was updated (ESO)
kubectl get secret app-secrets -n secrets-demo -o jsonpath='{.metadata.resourceVersion}'

# Check file in running pod (CSI)
kubectl exec -n secrets-demo deploy/secrets-demo -- cat /mnt/secrets/db-password

# Hit the /secrets endpoint — hashes should match after both methods update
kubectl port-forward svc/secrets-demo 8080:80 -n secrets-demo &
curl http://localhost:8080/secrets | jq '.rotation_sync'
```

## Key Insight: ESO vs CSI Rotation Behaviour

| | ESO | CSI |
|--|-----|-----|
| Secret updated in KV at t=0 | | |
| New value visible in K8s Secret | ~1 min | N/A (no K8s Secret) |
| New value visible in running pod | On next pod restart | ~2 min (no restart needed) |

**For credentials that must rotate without downtime** (e.g., TLS certs, DB passwords read on every request) — use CSI.

**For one-time bootstrap secrets** (e.g., API keys loaded at startup) — ESO is simpler.
