# Loki

## Overview

Log aggregation system. Unlike Elasticsearch, Loki indexes only metadata
(labels) — not full log text — which is what keeps storage and query cost
low. Log content is compressed and stored in chunks (filesystem or object
storage) and only fetched at query time for the streams matching your label
selector.

## Architecture

```
Container Logs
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

Deployed in **single-binary (monolithic) mode** by default for simplicity —
see Scaling below for when to move to microservices mode.

## Installation

As part of the umbrella chart:
```bash
helm install monitoring-stack ../../helm/monitoring-stack -n monitoring --create-namespace
```

Standalone:
```bash
helm repo add grafana https://grafana.github.io/helm-charts
helm install loki grafana/loki -n monitoring --create-namespace -f values.yaml
```

## Configuration

`values.yaml` — retention (`limits_config.retention_period`), storage
backend (filesystem by default; swap `storage_config` for S3/GCS/Azure Blob
in production so retention isn't bounded by a single PVC), and per-tenant
ingestion limits (`limits_config.ingestion_rate_mb`) that protect Loki from
a single noisy namespace.

## Supports

- Namespace filtering — every log line is labeled with `namespace`, `pod`,
  `container` by Promtail; filter with `{namespace="payments"}` in Grafana's
  Explore view.
- Log search — LogQL, e.g. `{namespace="payments"} |= "error" | json`.
- Labels — kept intentionally low-cardinality (see
  `docs/troubleshooting.md#loki-high-cardinality-errors`).
- Retention — `retention_period` in `values.yaml`, enforced by the compactor.
- Multi-tenant — `auth_enabled: true` + `X-Scope-OrgID` header support is
  present in `values.yaml` but **disabled by default**; enable it if
  multiple teams/clusters share one Loki and need hard isolation.

## Dashboards

Log panels on the Application dashboard and Grafana Explore — Loki is not a
Prometheus datasource so it has no dedicated dashboard JSON, only
`derivedFields`-linked log rows from `monitoring/grafana/datasources/loki.yaml`.

## Alert Rules

`monitoring/grafana/alerts/loki-error-rate.yaml` — Grafana-managed unified
alerting, since Alertmanager/Prometheus can't query Loki directly.

## Scaling

Single-binary mode handles small/medium clusters comfortably. Beyond
~50-100 GB/day ingest, switch to microservices mode
(`values.yaml: deploymentMode: Distributed`) so the write path (distributor,
ingester) and read path (querier, query-frontend) scale independently.

## Troubleshooting

See [`../../docs/troubleshooting.md#loki`](../../docs/troubleshooting.md#loki).

## References

- https://grafana.com/docs/loki/latest/
- https://grafana.com/docs/loki/latest/get-started/architecture/
