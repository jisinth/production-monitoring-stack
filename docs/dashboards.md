# Dashboards

Each dashboard has one source of truth — a raw Grafana JSON export in
`dashboards/*.json` — mirrored into a ConfigMap-wrapped copy at
`monitoring/grafana/dashboards/*.yaml` (what Grafana's sidecar actually
provisions, via the `ConfigMap` label `grafana_dashboard: "1"` — see
`monitoring/grafana/README.md`). Regenerate the wrapped copy whenever the raw
JSON changes.

| Dashboard | File | Primary datasource | Key panels |
|---|---|---|---|
| Cluster Overview | `cluster-overview.json` | Prometheus | Node count, pod count, cluster CPU/memory %, alert count |
| Nodes | `nodes.json` | Prometheus (node-exporter) | Per-node CPU, memory, disk, network, load average |
| Pods | `pods.json` | Prometheus (kube-state-metrics) | Pod restarts, phase, CPU/memory usage vs. requests/limits |
| Deployments | `deployments.json` | Prometheus (kube-state-metrics) | Desired vs. available replicas, rollout status |
| Ingress | `ingress.json` | Prometheus (ingress-nginx or similar) | Request rate, latency percentiles, 4xx/5xx rate |
| Network | `network.json` | Prometheus (node-exporter) | Bandwidth, errors/drops, DNS latency |
| Storage | `storage.json` | Prometheus (kube-state-metrics + kubelet) | PVC usage/capacity, IOPS, volume latency |
| Application | `application.json` | Prometheus (app `/metrics`) + Tempo | Requests/sec, latency (p50/p90/p99), error rate, throughput |

All dashboards use the standard variable set so they compose:

- `$datasource` — Prometheus datasource picker (for multi-cluster setups).
- `$cluster` — from the `cluster` label injected by `kube-prometheus-stack`.
- `$namespace` — templated from `kube_namespace_labels`.
- `$node` / `$pod` / `$deployment` — drill-down variables, scoped to the
  selected namespace.

## Import

If you're not using the sidecar provisioning, import manually:

Grafana UI → Dashboards → New → Import → upload the `.json` file → select the
`Prometheus` (and, for Application, `Tempo`) datasource.

## Adding a dashboard

1. Build it in the Grafana UI against a real datasource.
2. **Share → Export → Save to file** (not "Copy JSON to clipboard" — that
   drops the `__inputs`/`__requires` block other environments need).
3. Save to `dashboards/<name>.json`, then wrap it as a ConfigMap at
   `monitoring/grafana/dashboards/<name>.yaml` (label `grafana_dashboard: "1"`,
   JSON embedded under `data.<name>.json`).
4. Add a row to the table above and to `docs/roadmap.md` if it's tracking a
   new capability area.
5. `scripts/verify.sh` lints the JSON (valid schema, `panels` non-empty,
   `templating.list` variables all resolve) — run it before opening a PR.

## Business metrics

The Application dashboard's "Business Metrics" row is intentionally generic
(`http_requests_total`, `http_request_duration_seconds`) — see
`examples/sample-app/` for a minimal instrumented service using the
Prometheus client library that emits exactly these metrics, so the dashboard
works out of the box against the example.
