# Tempo

## Overview

Distributed tracing backend. Stores traces exported over OTLP by the
OpenTelemetry Collector and serves them to Grafana for search, service maps,
and trace-to-logs/trace-to-metrics correlation.

## Architecture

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

Deployed in single-binary (monolithic) mode by default, same tradeoff as
Loki — see Scaling.

## Installation

As part of the umbrella chart, or standalone:
```bash
helm repo add grafana https://grafana.github.io/helm-charts
helm install tempo grafana/tempo -n monitoring --create-namespace -f values.yaml
```

## Configuration

`values.yaml` — storage backend (filesystem by default, swap for object
storage in production), retention (`compactor.compaction.block_retention`),
and the `metrics_generator` (turns spans into RED-method Prometheus metrics
and powers Grafana's service map — enabled here since
`monitoring/grafana/datasources/tempo.yaml` references `serviceMap`).

## Supports

- **Trace search** — by trace ID or, with `search.enabled: true` (default),
  by tags (service name, span name, duration).
- **Latency** — p50/p90/p99 span duration, both per-trace and via the
  metrics-generator's aggregated histograms.
- **Error analysis** — spans with `status=error` are queryable directly;
  the metrics-generator also emits `traces_spanmetrics_calls_total` split by
  status code.
- **Service Map** — auto-derived from span parent/child relationships across
  services, rendered in Grafana's Tempo datasource "Service Graph" tab.

## Dashboards

No dedicated JSON dashboard (traces are explored ad hoc via Grafana's Tempo
datasource, not a fixed panel layout) — the Application dashboard links out
to Tempo via exemplars/derived fields instead.

## Alert Rules

None native to Tempo — alert on the metrics it *generates*
(`traces_spanmetrics_calls_total{status_code="STATUS_CODE_ERROR"}`) using a
standard PrometheusRule if you want SLO-style trace-based alerting.

## Scaling

Single-binary handles moderate trace volume. For high span throughput,
switch to microservices mode (`values.yaml: deploymentMode: Distributed`) to
scale the distributor/ingester (write path) independently from the
querier/query-frontend (read path).

## Troubleshooting

See [`../../docs/troubleshooting.md#tempo`](../../docs/troubleshooting.md#tempo).

## References

- https://grafana.com/docs/tempo/latest/
- https://grafana.com/docs/tempo/latest/metrics-generator/
