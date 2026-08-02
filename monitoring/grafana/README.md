# Grafana

## Overview

Visualization layer for Prometheus, Loki, and Tempo. Deployed via the
`grafana/grafana` Helm chart with datasources and dashboards provisioned as
ConfigMaps (no manual "Add datasource" clicking, no dashboard import UI).

## Architecture

```
Prometheus
     │
     ▼
  Grafana
     │
     ▼
Dashboards
     │
     ▼
Visualization
```

Grafana's sidecar container (`grafana.sidecar.datasources` /
`grafana.sidecar.dashboards`, enabled in `values.yaml`) watches for
ConfigMaps labeled `grafana_datasource: "1"` / `grafana_dashboard: "1"` in the
release namespace and hot-loads them — no restart required.

## Installation

As part of the umbrella chart:
```bash
helm install monitoring-stack ../../helm/monitoring-stack -n monitoring --create-namespace
```

Standalone:
```bash
helm repo add grafana https://grafana.github.io/helm-charts
helm install grafana grafana/grafana -n monitoring --create-namespace -f values.yaml
kubectl -n monitoring apply -f datasources/
kubectl -n monitoring apply -f dashboards/
```

## Configuration

- `datasources/` — `prometheus.yaml`, `loki.yaml`, `tempo.yaml`: each a
  ConfigMap wrapping a Grafana datasource provisioning file, including
  trace-to-logs and trace-to-metrics correlation on the Tempo datasource.
- `dashboards/` — the 8 core dashboards as ConfigMaps (JSON payload +
  `grafana_dashboard: "1"` label). Mirrors `../../dashboards/*.json`.
- `plugins/` — `plugins.yaml` lists any extra Grafana plugins to install via
  `grafana.plugins` in `values.yaml` (empty by default — core panels cover
  everything shipped here).
- `alerts/` — Grafana-managed unified alerting rules for panels that don't
  have a Prometheus-native equivalent (e.g. a Loki log-count alert).

## Dashboards

See [`../../docs/dashboards.md`](../../docs/dashboards.md) for the full list
and variable reference.

## Alert Rules

Most alerting lives in Prometheus/Alertmanager (see
[`../../docs/alerts.md`](../../docs/alerts.md)). Grafana's own unified
alerting (`alerts/loki-error-rate.yaml`) is used only where the datasource
being alerted on isn't Prometheus.

## Scaling

- Stateless by default (dashboards/datasources are provisioned, not
  hand-edited) — safe to run 2+ replicas behind a Service.
- For HA with user-created dashboards/annotations, point `grafana.ini` at a
  shared Postgres/MySQL backend (`values.yaml: grafana.env` /
  `grafana.database`) instead of the default embedded SQLite.

## Troubleshooting

See [`../../docs/troubleshooting.md#grafana`](../../docs/troubleshooting.md#grafana).

## References

- https://grafana.com/docs/grafana/latest/administration/provisioning/
- https://github.com/grafana/helm-charts/tree/main/charts/grafana
