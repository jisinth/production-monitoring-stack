# Promtail

## Overview

Log shipping agent — a DaemonSet that tails container logs from
`/var/log/pods/**/*.log` on each node, enriches each line with Kubernetes
metadata (namespace, pod, container, node) as labels, and pushes to Loki.

## Architecture

```
Container Logs
      │
      ▼
  Promtail
      │
      ▼
    Loki
```

## Installation

As part of the umbrella chart, or standalone:
```bash
helm repo add grafana https://grafana.github.io/helm-charts
helm install promtail grafana/promtail -n monitoring -f values.yaml
```

## Configuration

`values.yaml` — the `pipeline_stages` config controls label extraction
(namespace/pod/container come from the Kubernetes service discovery
`relabel_configs`, not from parsing log content) and any `labeldrop` rules
needed to prevent high-cardinality labels reaching Loki (see
`docs/troubleshooting.md#loki-high-cardinality-errors`).

Positions (how far Promtail has read into each file, so a restart doesn't
re-ship the whole log) are tracked in `/run/promtail/positions.yaml` on a
`hostPath` volume by default.

## Dashboards / Supports

See [`../loki/README.md`](../loki/README.md) — Promtail is purely a shipper,
it has no dashboards of its own.

## Alert Rules

None directly — if Promtail is down, `up{job="promtail"}` (scraped by
Prometheus via the ServiceMonitor in `values.yaml`) will reflect it; add a
generic `PromtailDown` alert alongside `NodeDown` in
`monitoring/prometheus/prometheusrules/kubernetes-critical.yaml` if you want
paging on log-shipping outages specifically.

## Scaling

DaemonSet — one pod per node, nothing to scale horizontally. If a node
generates enough log volume to bottleneck a single Promtail pod, raise
`resources.limits.cpu` in `values.yaml` rather than adding replicas.

## Troubleshooting

See [`../../docs/troubleshooting.md#promtail-not-shipping-logs`](../../docs/troubleshooting.md#promtail-not-shipping-logs).

## References

- https://grafana.com/docs/loki/latest/send-data/promtail/
