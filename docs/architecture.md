# Architecture

## Overall data flow

```
Applications
     │ /metrics
     ▼
   Metrics
     │
     ▼
 Prometheus
     │
     ▼
  Grafana
     │
     ▼
   Alerts
     │
     ▼
Slack / Teams / Email
     │
     ▼
Incident Response
```

## Full architecture

### Metrics path

```
Applications
     │
     ▼
Node Exporter
     │
     ▼
kube-state-metrics
     │
     ▼
Prometheus
     │
     ▼
Alertmanager
     │
     ▼
   Slack
     │
     ▼
 Grafana
```

- **Node Exporter** — one DaemonSet pod per node, exposes host-level metrics
  (CPU, memory, disk, network) on `:9100/metrics`.
- **kube-state-metrics** — exposes the *state* of Kubernetes objects
  (Deployment replica counts, Pod phase, PVC status) as Prometheus metrics —
  this is not the same as resource usage.
- **Prometheus** — scrapes both of the above plus every ServiceMonitor/PodMonitor
  in the cluster, evaluates recording + alert rules, stores in its local TSDB.
- **Alertmanager** — receives firing alerts from Prometheus, deduplicates,
  groups, and routes them to receivers.
- **Grafana** — queries Prometheus (and Loki/Tempo) for visualization.

### Logging path

```
Application Logs
     │
     ▼
 Promtail
     │
     ▼
   Loki
     │
     ▼
 Grafana
```

Promtail runs as a DaemonSet, tails container logs from
`/var/log/pods/**/*.log`, attaches Kubernetes metadata as labels (namespace,
pod, container), and ships to Loki. Loki indexes only labels (not full text),
which is what keeps it cheap at scale — see
[troubleshooting.md#loki-high-cardinality](troubleshooting.md#loki-high-cardinality-errors)
for the failure mode when label cardinality gets out of hand.

### Tracing path

```
Application
     │
     ▼
OpenTelemetry
     │
     ▼
   Tempo
     │
     ▼
 Grafana
```

Applications are instrumented with an OpenTelemetry SDK (or auto-instrumented
via the OTel Operator), export spans to the OpenTelemetry Collector
(`tracing/opentelemetry/otel-collector.yaml`), which batches and forwards to
Tempo over OTLP. Grafana's Tempo datasource supports trace-to-logs and
trace-to-metrics correlation (configured in
`monitoring/grafana/datasources/tempo.yaml`).

## Component responsibilities

| Component | Responsibility | Failure mode if missing |
|---|---|---|
| Prometheus | Scrape, store, evaluate rules | No metrics, no alerts |
| Alertmanager | Route/dedupe/silence alerts | Alerts fire but nobody is paged |
| Grafana | Visualize + alert (unified alerting) | No dashboards |
| Loki | Index + store logs | No log search, no log-based alerts |
| Promtail | Ship logs | Loki has no data |
| Tempo | Store traces | No distributed tracing |
| node-exporter | Host metrics | No CPU/memory/disk node dashboards |
| kube-state-metrics | K8s object state metrics | No pod/deployment/PVC dashboards |
| metrics-server | `kubectl top`, HPA metrics | HPA can't scale, no `kubectl top` |

## GitOps

```
Git Push → ArgoCD → Helm → Deploy Monitoring → Verify
```

Argo CD watches this repo and reconciles `helm/monitoring-stack` into the
cluster. Sync waves guarantee ordering:

1. Wave `-1`: CRDs (`prometheus-operator-crds`)
2. Wave `0`: Prometheus Operator, Grafana Operator (if used)
3. Wave `1`: Prometheus, Alertmanager, Grafana, Loki, Tempo
4. Wave `2`: ServiceMonitors, PrometheusRules, dashboards, alert receivers

## Multi-cluster

```
Cluster A
     │
     ▼
Remote Write
     │
     ▼
Central Prometheus
     │
     ▼
  Grafana
```

Workload clusters run a lightweight Prometheus (short local retention,
e.g. 2h) that `remote_write`s to a central, high-retention Prometheus (or
Thanos/Mimir). See
`monitoring/prometheus/examples/remote-write-workload-cluster.yaml`.

## Incident workflow

```
Alert → Slack → Engineer → Dashboard → Logs → Trace → Root Cause → Fix
```

An Alertmanager notification includes deep links to the relevant Grafana
dashboard (via the `runbook_url` and `dashboard_url` annotations on each
PrometheusRule) — from there, an engineer pivots to Loki logs for the same
pod/time-range, then to the Tempo trace ID logged alongside the error, to
find root cause.

## Sizing

Defaults in `helm/monitoring-stack/values.yaml` target a small/medium
cluster (≤50 nodes). Guidance for larger clusters:

| Cluster size | Prometheus retention | Prometheus resources | Loki retention |
|---|---|---|---|
| ≤50 nodes | 15d | 1 CPU / 2Gi | 7d |
| 50–200 nodes | 15d + remote_write to Thanos/Mimir | 2 CPU / 4Gi | 14d + object storage |
| 200+ nodes | Federated/sharded Prometheus | 4+ CPU / 8Gi+ | Loki in microservices mode |
