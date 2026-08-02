# Alertmanager

## Overview

Receives firing alerts from Prometheus, deduplicates and groups them, and
routes them to Slack, Microsoft Teams, and/or email based on severity and
namespace/team labels.

## Architecture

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

## Installation

Deployed as part of `kube-prometheus-stack` (see
`monitoring/prometheus/values.yaml`, which sets `alertmanager.enabled: false`
on the subchart — Alertmanager is instead configured directly here so its
routing config can be versioned independently):

```bash
helm upgrade monitoring-stack-kube-prom prometheus-community/kube-prometheus-stack \
  -n monitoring --reuse-values \
  --set alertmanager.enabled=true \
  -f values.yaml

kubectl -n monitoring create secret generic alertmanager-monitoring-stack-kube-prom-alertmanager \
  --from-file=alertmanager.yaml=alertmanager.yaml \
  --dry-run=client -o yaml | kubectl apply -f -
```

## Configuration

- `values.yaml` — Helm values for the Alertmanager sub-chart: replica count,
  resources, storage.
- `alertmanager.yaml` — the routing tree and receivers (Slack webhook, Teams
  connector, SMTP). **Secrets (webhook URLs, SMTP credentials) are not
  committed here** — reference them via `${SLACK_API_URL}`-style
  placeholders and inject the real values through the Secret shown above or
  a sealed-secrets/External Secrets Operator resource.

## Dashboards

Alertmanager itself is scraped by Prometheus (`kube-prometheus-stack`
enables this by default) — see the "Alertmanager" panels on the
Cluster Overview dashboard for notification success/failure rates.

## Alert Rules

Alertmanager doesn't define rules (that's Prometheus's job — see
[`../prometheus/README.md`](../prometheus/README.md)); it only routes what
Prometheus sends it. Full routing tree: [`../../docs/alerts.md`](../../docs/alerts.md).

## Scaling

Run 3 replicas in production (`values.yaml: alertmanager.alertmanagerSpec.replicas: 3`)
— Alertmanager gossips state between replicas so any one can be lost without
dropping notifications, but 2 replicas can't form a majority during a
netsplit.

## Troubleshooting

See [`../../docs/troubleshooting.md#alertmanager`](../../docs/troubleshooting.md#alertmanager).

## References

- https://prometheus.io/docs/alerting/latest/configuration/
- https://prometheus.io/docs/alerting/latest/notification_examples/
