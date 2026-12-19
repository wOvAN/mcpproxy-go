# mcpproxy

Helm chart for [MCPProxy](https://github.com/smart-mcp-proxy/mcpproxy-go) -
smart MCP proxy - using the official **server edition** image
(`ghcr.io/smart-mcp-proxy/mcpproxy-server`).

## Requirements

- Kubernetes >= 1.22
- A default StorageClass (or set `persistence.storageClass` /
  `persistence.existingClaim`). The volume holds BBolt (`config.db`), the
  search index and logs, and must be ReadWriteOnce.
- An IngressController only if `ingress.enabled=true`.

## Install

```bash
# Minimal: ClusterIP service, generated API key, 1 GiB PVC
helm install mcpproxy . -n mcpproxy --create-namespace

# With upstream servers and auth, exposed via the default IngressClass
helm install mcpproxy . -n mcpproxy --create-namespace \
  --set ingress.enabled=true \
  --set ingress.hosts[0].host=mcp.example.com \
  --set ingress.tls[0].secretName=mcp-tls \
  --set 'ingress.tls[0].hosts[0]=mcp.example.com' \
  --set config.require_mcp_auth=true \
  --set 'config.trusted_hosts[0]=mcp.example.com' \
  --set 'trustedProxies[0]=10.244.0.0/16' \
  --set 'config.mcpServers[0].name=github' \
  --set 'config.mcpServers[0].url=https://api.github.com/mcp' \
  --set 'config.mcpServers[0].protocol=http'
```

TLS certificates are not created by this chart; provide a Secret referenced
from `ingress.tls`. With cert-manager, one `Certificate` per namespace (issuer
names are site-specific, so it stays outside the chart):

```yaml
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: mcp, namespace: mcpproxy}
spec:
  dnsNames: ["mcp.example.com"]
  secretName: mcp-tls
  issuerRef: {kind: ClusterIssuer, name: <your-issuer>}
```

## Endpoints

| Path | What | Auth |
|------|------|------|
| `/` , `/ui/` | Web UI | API key on first call |
| `/api/v1/*` | REST API | `X-API-Key: <key>` |
| `/mcp` | MCP (streamable HTTP) | none, or `Authorization: Bearer <key>` when `config.require_mcp_auth=true` |
| `/healthz`, `/readyz` | probes | none (used by the chart) |
| `/metrics` | Prometheus | admin key required |

API key: `kubectl -n <ns> get secret <release> -o jsonpath='{.data.api_key}' | base64 -d`

## Sizing and limits

- **One replica, Recreate strategy** (hardcoded): `config.db` is BBolt, a
  single-writer embedded DB. HA would need a different storage backend.
- Behind any reverse proxy set `config.require_mcp_auth=true` - without it
  `/mcp` serves anonymous callers - plus `config.trusted_hosts` and
  `trustedProxies` (see docs/configuration.md in the repo).
- Non-root pods: the app requires `/data` to be owned by the process uid, so
  `podSecurityContext.runAsNonRoot` needs a StorageClass that applies
  `fsGroup` (hostPath provisioners do not).

## Values (the unusual ones)

| Key | Default | Meaning |
|-----|---------|---------|
| `apiKey.create` | `true` | Generate (and persist via lookup) or reuse the REST API key; see also `apiKey.existingSecret` |
| `config` | `{}` | Whole `mcp_config.json` as a read-only ConfigMap; empty = app defaults in the data volume |
| `telemetry.enabled` | `false` | Outbound telemetry (the app default is on) |
| `trustedProxies` | `[]` | `MCPPROXY_TRUSTED_PROXIES`: real client IPs in the activity log |
| `oauthTokenEncryption.existingSecret` | `""` | Encrypt upstream OAuth tokens in `config.db` |
| `extraEnv` / `extraEnvFrom` | `[]` | Everything else the app reads from the environment |

## Team deployment (SSO)

Set `publicUrl` (IdP redirect_uri and Secure cookies are derived from it),
turn on `config.server_edition` with OIDC, and inject the client secret via a
Secret through `extraEnvFrom` - the full pattern with all keys is in the
values comments and in the repo's `docs/operations/deploying-for-a-team.md`.
The chart already runs the core with `--enable-socket=false` (the tray socket
bypasses the API key) and `HEADLESS=true`. Behind nginx-ingress add the SSE
annotations from the values comments for `/events`.

## Upgrading

Pass the **same values file** every upgrade (`helm upgrade mcpproxy . -f my-values.yaml`).
Partial `--set` upgrades reuse stored values unreliably after a `helm rollback`
(a revision whose resources were removed can drop them), which has deleted
Ingresses in practice.
