# kube-state-metrics

## Overview

Exposes the *state* of Kubernetes objects (Deployment replica counts, Pod
phase, PVC status, Job completion, Node conditions) as Prometheus metrics —
distinct from resource usage, which comes from node-exporter/cAdvisor.

## Architecture

```
Cluster
   │
   ▼
kube-state-metrics
   │
   ▼
 Metrics
   │
   ▼
Prometheus
   │
   ▼
Dashboard
```

## Installation

Enabled by default via `monitoring/prometheus/values.yaml`
(`kubeStateMetrics.enabled: true`). Standalone:
```bash
helm install kube-state-metrics prometheus-community/kube-state-metrics \
  -n monitoring --create-namespace -f values.yaml
```

## Configuration

`values.yaml` in this directory. Notably `metricLabelsAllowlist` — by
default kube-state-metrics does not surface arbitrary object labels/annotations
as metric labels (to control cardinality); add specific label keys there if a
dashboard needs to group by a custom label (e.g. `team`).

## Dashboards

[`Pods`](../../docs/dashboards.md) and [`Deployments`](../../docs/dashboards.md)
are built primarily on kube-state-metrics; `Storage` uses it for PVC/PV
status alongside kubelet volume stats.

## Alert Rules

`PodCrashLooping`, `PodNotReady`, `DeploymentReplicasMismatch` — see
[`../../docs/alerts.md`](../../docs/alerts.md).

## Scaling

Single replica is fine up to a few thousand objects. Beyond that, enable
sharding (`values.yaml: autosharding.enabled: true`) so each shard only
watches a subset of objects.

## Troubleshooting

If `kube_pod_*` metrics are missing for a namespace, check
`--namespaces`/`--namespaces-denylist` flags in `values.yaml` haven't
excluded it.

## References

- https://github.com/kubernetes/kube-state-metrics
- https://github.com/kubernetes/kube-state-metrics/blob/main/docs/README.md
