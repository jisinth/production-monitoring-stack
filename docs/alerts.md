# Alerts

## Rule files

Alert rules are defined twice, intentionally kept in sync:

- `alerts/*.yaml` — plain Prometheus rule-group YAML (portable, easy to read
  in a PR diff).
- `monitoring/prometheus/prometheusrules/*.yaml` — the same rules wrapped as
  `PrometheusRule` CRDs so the Prometheus Operator picks them up automatically
  (matched via the `release: monitoring-stack` label — see
  `monitoring/prometheus/README.md`).

| File | Alerts |
|---|---|
| `cpu.yaml` | `HighNodeCPU`, `HighContainerCPUThrottling` |
| `memory.yaml` | `HighNodeMemory`, `ContainerOOMKilled` |
| `disk.yaml` | `NodeDiskFillingUp`, `NodeDiskFull` |
| `pods.yaml` | `PodCrashLooping`, `PodNotReady`, `DeploymentReplicasMismatch` |
| `ingress.yaml` | `IngressHighErrorRate`, `IngressHighLatency` |
| `ssl.yaml` | `CertificateExpiringSoon`, `CertificateExpired` |
| `network.yaml` | `HighNetworkErrorRate`, `HighDNSLatency` |

Plus cluster-critical alerts shipped directly in
`monitoring/prometheus/prometheusrules/`: `NodeDown`, `KubeAPIServerDown`.

Every alert carries:
- `severity`: `critical` | `warning` | `info` — drives Alertmanager routing.
- `annotations.summary` / `description` — templated with the firing labels.
- `annotations.runbook_url` — link into `docs/troubleshooting.md#<anchor>`.

## Routing

```
Prometheus Alert
       │
       ▼
 Alertmanager
       │
       ▼
   Routing
       │
       ▼
     Slack
       │
       ▼
     Teams
       │
       ▼
    Email
```

Configured in `monitoring/alertmanager/alertmanager.yaml`:

- `severity: critical` → pages Slack `#incidents` **and** emails on-call.
- `severity: warning` → Slack `#alerts` only.
- `severity: info` → Slack `#alerts-info`, no email.
- Alerts with `namespace` label matching a team's namespace get routed to
  that team's channel via `routes[].match`.

Silence a noisy alert without editing rules:

```bash
kubectl -n monitoring exec deploy/monitoring-stack-kube-prom-alertmanager -- \
  amtool silence add alertname="PodCrashLooping" namespace="staging" \
  --comment "known flaky job, tracked in JIRA-1234" --duration 4h
```

## Adding an alert

1. Add the rule group to the relevant `alerts/<category>.yaml`.
2. Mirror it into `monitoring/prometheus/prometheusrules/<category>.yaml` as
   a `PrometheusRule`.
3. Add a routing entry in `alertmanager.yaml` if it needs anything other than
   the default route.
4. Add a matching section to `docs/troubleshooting.md` at the anchor your
   `runbook_url` points to.
5. Simulate it (see below) before merging.

## Simulating alerts

There's no need to wait for a real node to go down to test routing. Force a
rule to fire immediately:

```bash
# Example: force PodCrashLooping
kubectl run crash-test --image=busybox --restart=Never -n monitoring \
  -- sh -c "exit 1"
```

or push a synthetic metric via `promtool`:

```bash
echo 'node_filesystem_avail_bytes{mountpoint="/"} 100' | \
  kubectl -n monitoring exec -i deploy/monitoring-stack-kube-prom-prometheus -- \
  promtool test rules -
```

A first-class `monitor-stack simulate <scenario>` command (high-cpu,
pod-crash, disk-full) is on the [roadmap](roadmap.md) but not implemented in
this release.
