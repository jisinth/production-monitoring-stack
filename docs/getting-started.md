# Getting Started

## Prerequisites

- A Kubernetes cluster (1.26+) with `kubectl` access.
- [Helm](https://helm.sh/) 3.12+.
- Enough capacity for the default footprint (~2 vCPU / 4 GiB RAM combined
  across Prometheus, Grafana, Alertmanager, Loki, and Tempo at default
  retention/replica settings — see [architecture.md](architecture.md#sizing)).
- (Optional, for GitOps) Argo CD installed in the cluster.

## Install everything

```bash
git clone https://github.com/jisinth/production-monitoring-stack.git
cd production-monitoring-stack
scripts/install.sh
```

`scripts/install.sh` will:
1. Create the `monitoring` namespace.
2. Add and update the required Helm repos (`prometheus-community`, `grafana`).
3. Install the umbrella chart at `helm/monitoring-stack` with the values in
   `helm/monitoring-stack/values.yaml`.
4. Wait for all deployments/statefulsets to become ready.

Verify:

```bash
scripts/verify.sh
```

This checks that Prometheus, Grafana, Alertmanager, Loki, and Tempo pods are
`Running`/`Ready`, and that Prometheus has at least one healthy target per
ServiceMonitor.

## Access the UIs

```bash
# Grafana (default admin / see helm/monitoring-stack/values.yaml for password)
kubectl -n monitoring port-forward svc/monitoring-stack-grafana 3000:80

# Prometheus
kubectl -n monitoring port-forward svc/monitoring-stack-kube-prom-prometheus 9090:9090

# Alertmanager
kubectl -n monitoring port-forward svc/monitoring-stack-kube-prom-alertmanager 9093:9093
```

Grafana ships pre-provisioned with Prometheus, Loki, and Tempo datasources
(see `monitoring/grafana/datasources/`) and all 8 dashboards in
`dashboards/`.

## Install only one module

Each module under `monitoring/`, `logging/`, and `tracing/` has its own
`values.yaml` and can be installed standalone. Example — logging only:

```bash
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

helm install loki grafana/loki -n monitoring --create-namespace \
  -f logging/loki/values.yaml

helm install promtail grafana/promtail -n monitoring \
  -f logging/promtail/values.yaml
```

## Configure alert routing

Edit `monitoring/alertmanager/alertmanager.yaml` to point at your Slack
webhook / Teams connector / SMTP relay, then:

```bash
kubectl -n monitoring create secret generic alertmanager-config \
  --from-file=alertmanager.yaml=monitoring/alertmanager/alertmanager.yaml \
  --dry-run=client -o yaml | kubectl apply -f -
```

See [alerts.md](alerts.md) for the full routing tree and how to add a
receiver.

## GitOps

Point Argo CD at this repo:

```bash
kubectl apply -f examples/argocd/application.yaml
```

Argo CD will sync `helm/monitoring-stack` on every push to `main`. Sync waves
ensure CRDs (Prometheus Operator) land before the resources that depend on
them — see the `argocd.argoproj.io/sync-wave` annotations in
`helm/monitoring-stack/templates/`.

## Uninstall

```bash
scripts/uninstall.sh
```

This does **not** delete PersistentVolumeClaims by default (so you don't lose
your metrics/logs history by accident) — pass `--purge` to also remove PVCs.

## Next steps

- [architecture.md](architecture.md) — how the pieces fit together.
- [dashboards.md](dashboards.md) — what each dashboard shows.
- [alerts.md](alerts.md) — alert rules and routing.
- [troubleshooting.md](troubleshooting.md) — common failure modes.
