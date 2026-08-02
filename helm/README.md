# Helm

`monitoring-stack/` is the umbrella chart that deploys the entire platform
(Prometheus, Grafana, Alertmanager, Loki, Promtail, Tempo, OpenTelemetry
Collector) as one Helm release, wiring each sub-chart's values from the
per-module `values.yaml` files under `monitoring/`, `logging/`, and
`tracing/`.

```bash
helm dependency build helm/monitoring-stack
helm install monitoring-stack helm/monitoring-stack -n monitoring --create-namespace
```

Each module can also be installed standalone using its own `values.yaml` —
see that module's README for the direct `helm install` command. Use the
umbrella chart when you want everything managed as a single Helm
release/Argo CD `Application` (see `examples/argocd/application.yaml`).
