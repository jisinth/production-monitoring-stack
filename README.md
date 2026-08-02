# production-monitoring-stack

**Enterprise-grade Kubernetes Observability Platform**

A complete, GitOps-deployable monitoring, logging, tracing, and alerting
platform for Kubernetes — metrics (Prometheus), dashboards (Grafana), alerting
(Alertmanager), logging (Loki + Promtail), and distributed tracing
(Tempo + OpenTelemetry), wired together with production-ready Helm values,
dashboards, and alert rules out of the box.

[![CI](https://github.com/jisinth/production-monitoring-stack/actions/workflows/ci.yaml/badge.svg)](https://github.com/jisinth/production-monitoring-stack/actions/workflows/ci.yaml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

## What this gives you

| Capability | Stack |
|---|---|
| Metrics | Prometheus, node-exporter, kube-state-metrics, metrics-server |
| Dashboards | Grafana (8 production dashboards included) |
| Alerting | Alertmanager → Slack / Teams / Email |
| Logging | Loki + Promtail (Fluent Bit alternative included) |
| Tracing | Tempo + OpenTelemetry Collector |
| Kubernetes packaging | Helm (umbrella chart + per-module charts) |
| GitOps | Argo CD compatible `Application` manifests |
| CI | GitHub Actions: Helm lint, YAML validate, kubeconform, Trivy scan |

## Quick start

```bash
git clone https://github.com/jisinth/production-monitoring-stack.git
cd production-monitoring-stack
scripts/install.sh          # installs everything into the `monitoring` namespace
scripts/verify.sh           # checks all components came up healthy
```

Or deploy just what you need:

```bash
helm install monitoring-stack ./helm/monitoring-stack \
  -n monitoring --create-namespace \
  -f helm/monitoring-stack/values.yaml
```

See [docs/getting-started.md](docs/getting-started.md) for the full walkthrough,
including installing an individual module (e.g. only Loki, or only Tempo).

## Repository structure

```
production-monitoring-stack/
├── docs/                 getting-started, architecture, dashboards, alerts,
│                         troubleshooting, roadmap
├── monitoring/
│   ├── prometheus/       values.yaml, ServiceMonitors, PrometheusRules,
│   │                     recording rules, alerts, examples
│   ├── grafana/          datasources, dashboard provisioning, dashboards
│   ├── alertmanager/     routing config (Slack / Teams / Email)
│   ├── node-exporter/
│   ├── kube-state-metrics/
│   └── metrics-server/
├── logging/
│   ├── loki/
│   ├── promtail/
│   └── fluent-bit/       (drop-in alternative to promtail)
├── tracing/
│   ├── tempo/
│   └── opentelemetry/
├── dashboards/           product-facing copies of the 8 core dashboards
├── alerts/               product-facing copies of the alert rules
├── examples/             a sample instrumented app + ServiceMonitor
├── scripts/              install.sh / verify.sh / uninstall.sh
├── helm/                 umbrella chart deploying the full platform
└── .github/workflows/    CI: lint, validate, kubeconform, security scan
```

## Architecture

```
Applications
     │
     ▼
Node Exporter ──┐
                 ├──▶ Prometheus ──▶ Alertmanager ──▶ Slack / Teams / Email
kube-state-metrics ┘        │
                             ▼
                          Grafana ◀── Loki ◀── Promtail ◀── Application Logs
                             ▲
                             └──── Tempo ◀── OpenTelemetry ◀── Application
```

Full diagrams and module-by-module breakdowns: [docs/architecture.md](docs/architecture.md).

## Dashboards

Cluster Overview · Nodes · Pods · Deployments · Ingress · API Server ·
Storage · Network · Application (business) metrics.

Details, screenshots, and variables for each: [docs/dashboards.md](docs/dashboards.md).

## Alerting

Out of the box: node down, pod crash-loop, high CPU, high memory, disk full,
API server down, certificate expiry, ingress 5xx rate, DNS latency.
Routing rules and how to add your own: [docs/alerts.md](docs/alerts.md).

## GitOps deployment

```
Git Push → ArgoCD → Helm → Deploy Monitoring → Verify
```

Argo CD `Application` examples live in `examples/argocd/`. See
[docs/getting-started.md#gitops](docs/getting-started.md#gitops) for the
sync-wave ordering (CRDs → Prometheus Operator → everything else).

## Multi-cluster

Ship metrics from workload clusters to a central Prometheus via `remote_write`
and view them all from one Grafana:

```
Cluster A ──remote_write──▶ Central Prometheus ──▶ Grafana
Cluster B ──remote_write──┘
```

Config: `monitoring/prometheus/examples/remote-write-workload-cluster.yaml`.

## Roadmap

See [docs/roadmap.md](docs/roadmap.md) for the full versioned roadmap
(HA, backups, AI anomaly detection, capacity forecasting, cost dashboards,
SLO/SLI monitoring) and the planned `monitor-stack` CLI
(production readiness score, dashboard generator, alert simulator, capacity
planner) — none of which are implemented yet in this release.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
