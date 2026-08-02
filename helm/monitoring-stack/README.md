# monitoring-stack (umbrella chart)

Deploys Prometheus, Grafana, Alertmanager, Loki, Promtail, Tempo, and the
OpenTelemetry Collector as one Helm release.

## Install

```bash
helm dependency build .
helm install monitoring-stack . -n monitoring --create-namespace --wait --timeout 10m
```

## Disable a module

Every sub-chart has an `enabled` flag (see `Chart.yaml` conditions):
```bash
helm upgrade --install monitoring-stack . \
  --set tempo.enabled=false \
  --set opentelemetry-collector.enabled=false
```

## What this chart does NOT manage

ServiceMonitors, PrometheusRules, and Grafana dashboard ConfigMaps live
outside this chart (under `../../monitoring/prometheus/servicemonitors/`,
`../../monitoring/prometheus/prometheusrules/`, and
`../../monitoring/grafana/dashboards/`) and are applied separately —
`scripts/install.sh` does this automatically after `helm install`. They're
kept out of the chart so they can be edited/reviewed as plain
YAML/JSON without a `helm template` round-trip.

See [`../../docs/getting-started.md`](../../docs/getting-started.md) for the
full install flow and [`../README.md`](../README.md) for how this chart
relates to the per-module standalone installs.
