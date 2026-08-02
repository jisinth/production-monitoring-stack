# Roadmap

## Version 1.0 — shipped in this release
- Prometheus (values, ServiceMonitors, PrometheusRules, recording rules)
- Grafana (datasources, provisioning, 8 dashboards)
- Alertmanager (routing to Slack / Teams / Email)

## Version 2.0
- Loki
- Promtail
- Node Exporter

## Version 3.0
- Tempo
- OpenTelemetry
- Recording rules (expanded — SLO burn-rate rules)

## Version 4.0
- Multi-cluster (remote_write federation, documented in `docs/architecture.md`)
- GitOps (Argo CD `Application` examples in `examples/argocd/`)
- High Availability (Prometheus/Alertmanager replica sets, Grafana HA with
  shared Postgres)

## Version 5.0 (not started)
- AI anomaly detection
- Capacity forecasting
- Cost dashboards
- SLO/SLI monitoring
- Incident timeline generation

## Planned CLI — `monitor-stack`

Not implemented in this repository yet. Tracked here so the interface is
agreed before anyone starts building it.

### `monitor-stack doctor`
Production readiness score against a checklist (monitoring/logging/tracing
installed and scraping, HA replica counts, backup jobs present):
```
Production Readiness Score

Monitoring       ✅
Logging          ✅
Tracing          ⚠
HA               ❌
Backups          ❌

Score: 82/100
```

### `monitor-stack generate-dashboard <kind> <name>`
Generate a starter Grafana dashboard JSON from a live Kubernetes resource's
labels/metrics (e.g. `monitor-stack generate-dashboard deployment nginx`).

### `monitor-stack simulate <scenario>`
Force a specific alert condition (`high-cpu`, `pod-crash`, `disk-full`) to
fire, for testing routing without waiting for a real failure — see the
manual equivalents in [alerts.md#simulating-alerts](alerts.md#simulating-alerts).

### `monitor-stack analyze` (Capacity Planner + AI Assistant)
Analyze historical Prometheus metrics to project CPU/memory/storage growth,
recommend a node count and scaling timeline, and (later) surface likely root
causes for a metric change:
```
Analysis

CPU usage increased 42%

Most likely cause:
Deployment "payment-service"

Recommendation:
Increase replicas from 3 → 5

Confidence: 94%
```

Contributions toward any of these are welcome — open an issue describing
which piece you want to tackle before sending a PR, so scope doesn't overlap.
