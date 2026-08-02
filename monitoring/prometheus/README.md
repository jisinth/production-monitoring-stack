# Prometheus

## Overview

Metrics collection, storage, and alert rule evaluation for the cluster. Built
on the `prometheus-community/kube-prometheus-stack` Helm chart (Prometheus
Operator + Prometheus + Alertmanager + node-exporter + kube-state-metrics as
sub-charts), configured via `values.yaml` in this directory.

## Architecture

```
Application Metrics
        │
        ▼
 ServiceMonitor
        │
        ▼
   Prometheus
        │
        ▼
     TSDB
        │
        ▼
    Query
```

Prometheus Operator watches for `ServiceMonitor`/`PodMonitor`/`PrometheusRule`
custom resources cluster-wide (or namespace-scoped, per
`values.yaml: prometheus.prometheusSpec.serviceMonitorNamespaceSelector`) and
regenerates Prometheus's scrape config automatically — no manual
`prometheus.yml` editing required for new targets.

## Installation

As part of the umbrella chart (recommended):
```bash
helm install monitoring-stack ../../helm/monitoring-stack -n monitoring --create-namespace
```

Standalone:
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install kube-prom prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace -f values.yaml -f prometheus.yaml
```

## Configuration

- `values.yaml` — Helm values for the `kube-prometheus-stack` chart: retention,
  resource requests/limits, storage class, remote_write targets, Alertmanager
  and Grafana sub-chart toggles (disabled here — Grafana is managed by
  `monitoring/grafana/` instead).
- `prometheus.yaml` — extra `prometheusSpec` overrides layered on top of
  `values.yaml` (kept separate so CI can `helm template` against just the
  base chart values without needing the full override set).
- `servicemonitors/` — `ServiceMonitor` CRDs for the bundled components
  (kubelet, kube-apiserver, ingress-nginx, and the `examples/sample-app`).
- `prometheusrules/` — the CRD-wrapped alert + recording rules Prometheus
  Operator actually loads (mirrors `alerts/` and `recording-rules/`).
- `alerts/` — human-readable copies of the alerting rule groups (same content
  as the `alerts:` block inside each `prometheusrules/*.yaml`).
- `recording-rules/` — pre-aggregated queries (e.g. `job:http_requests:rate5m`)
  used by dashboards to avoid expensive ad-hoc aggregation at render time.
- `examples/` — `remote-write-workload-cluster.yaml` for multi-cluster
  federation (see `docs/architecture.md#multi-cluster`).

## Dashboards

Consumes queries from all dashboards in `dashboards/` and
`monitoring/grafana/dashboards/` — this is the datasource for every panel
except the log/trace panels on the Application dashboard.

## Alert Rules

See [`../../alerts.md`](../../docs/alerts.md) for the full list and routing.
Rule groups here: `cpu`, `memory`, `disk`, `pods`, `ingress`, `ssl`, `network`,
plus `kubernetes-critical` (`NodeDown`, `KubeAPIServerDown`).

## Scaling

- Vertical: raise `prometheus.prometheusSpec.resources` in `values.yaml`.
- Horizontal (sharding): set
  `prometheus.prometheusSpec.shards: N` — Prometheus Operator hash-shards
  targets across replicas.
- Long-term storage: point `remoteWrite` at Thanos or Mimir and drop local
  `retention` to a few hours once the write path is confirmed healthy.

## Troubleshooting

See [`../../docs/troubleshooting.md#prometheus`](../../docs/troubleshooting.md#prometheus).

## References

- https://github.com/prometheus-operator/kube-prometheus
- https://prometheus.io/docs/prometheus/latest/configuration/configuration/
- https://prometheus.io/docs/practices/rules/
