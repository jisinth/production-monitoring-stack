# Troubleshooting

## Prometheus

### `prometheus-target-down`
ServiceMonitor's selector doesn't match any Service, or the target's
`/metrics` port isn't reachable.
```bash
kubectl -n monitoring get servicemonitor
kubectl -n monitoring exec deploy/monitoring-stack-kube-prom-prometheus -- \
  wget -qO- localhost:9090/api/v1/targets | jq '.data.activeTargets[] | select(.health!="up")'
```
Check `spec.selector.matchLabels` on the ServiceMonitor matches the target
Service's labels exactly, and that the Service has a port named the same as
`spec.endpoints[].port`.

### `HighNodeCPU` / `HighNodeMemory` firing constantly
Confirm it isn't a sizing issue vs. a real leak — check
`node_load1 / count(node_cpu_seconds_total{mode="idle"})` isn't just
under-provisioned nodes. If real, see `docs/architecture.md#sizing`.

### Prometheus pod OOMKilled
Usually too many active series. Check cardinality:
```bash
kubectl -n monitoring exec deploy/monitoring-stack-kube-prom-prometheus -- \
  wget -qO- localhost:9090/api/v1/status/tsdb | jq '.data.seriesCountByMetricName[:10]'
```
Fix at the source (drop high-cardinality labels via `metric_relabel_configs`)
rather than just raising memory limits.

## Alertmanager

### Alerts firing in Prometheus but no Slack message
1. `kubectl -n monitoring logs deploy/monitoring-stack-kube-prom-alertmanager`
   — look for webhook POST failures (expired/rotated Slack webhook URL).
2. Confirm the alert's labels actually match a `route.match`/`match_re` —
   unmatched alerts fall through to `route.receiver` (the default), which may
   be a no-op receiver in some configs.
3. Check it isn't silenced: `amtool silence query`.

## Grafana

### Dashboard panels show "No data"
- Datasource UID mismatch — dashboards reference `${DS_PROMETHEUS}` etc.; if
  you imported a dashboard's JSON but the provisioned datasource has a
  different UID, panels break. Re-provision via the sidecar
  (`monitoring/grafana/dashboards/`) rather than manual import.
- Time range vs. Prometheus retention — dashboard defaults to "Last 6 hours";
  if Prometheus retention is shorter than the query lookback, older panels
  (7d/30d) will be empty.

## Loki

### Loki high-cardinality errors
```
too many outstanding requests / per-stream rate limit exceeded
```
This means a label (commonly `pod` on a Deployment with frequent restarts, or
an app-injected `trace_id` label) has too many unique values. Loki indexes
labels, not content — fix by removing the offending label in
`logging/promtail/values.yaml` (`pipeline_stages` → `labeldrop`), not by
raising Loki's limits.

### Promtail not shipping logs
```bash
kubectl -n monitoring logs daemonset/promtail | grep -i error
```
Common cause: `positions.yaml` PVC full, or the DaemonSet lacks the
`hostPath` mount for `/var/log/pods` (check `logging/promtail/values.yaml`
`extraVolumes`).

## Tempo

### Traces not appearing in Grafana
1. Confirm the app is actually exporting: check the OpenTelemetry Collector
   logs for received spans (`tracing/opentelemetry/otel-collector.yaml` sets
   `logging` as a debug exporter alongside `otlp/tempo`).
2. Confirm Tempo's ingester isn't rejecting due to trace size/rate limits —
   check `tempo_discarded_spans_total`.
3. Grafana's Tempo datasource `search` requires Tempo's `metrics_generator`
   or the search API enabled — see `tracing/tempo/values.yaml`.

## General

### `helm upgrade` hangs / times out
Almost always a CRD race — Prometheus Operator CRDs must exist before the
`PrometheusRule`/`ServiceMonitor` resources that reference them apply. If
using Argo CD, confirm sync-wave ordering (see `docs/architecture.md#gitops`).
If installing manually:
```bash
helm install monitoring-stack ./helm/monitoring-stack -n monitoring --create-namespace --wait --timeout 10m
```

### Everything looks healthy but `scripts/verify.sh` fails
Run it with `-v` for the specific check that failed — it validates pod
readiness, Prometheus target health, and Grafana datasource connectivity
separately, and prints which one broke.
