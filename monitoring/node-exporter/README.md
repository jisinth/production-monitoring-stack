# Node Exporter

## Overview

Exposes host-level metrics (CPU, memory, disk, network, filesystem) for every
node in the cluster on `:9100/metrics`.

## Architecture

```
Cluster
   │
   ▼
Node Exporter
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

Runs as a DaemonSet with `hostNetwork: true` and `hostPID: true` so it can
read host-level `/proc` and `/sys` metrics rather than the container's own.

## Installation

Enabled by default via `monitoring/prometheus/values.yaml`
(`nodeExporter.enabled: true`, a sub-chart of `kube-prometheus-stack`).
Standalone:
```bash
helm install node-exporter prometheus-community/prometheus-node-exporter \
  -n monitoring --create-namespace -f values.yaml
```

## Configuration

`values.yaml` in this directory — resource limits and the collector
allow/deny list (some collectors like `wifi` or `infiniband` are disabled by
default since most clusters don't have that hardware).

## Dashboards

[`Nodes`](../../docs/dashboards.md) is built entirely on node-exporter
metrics.

## Alert Rules

`HighNodeCPU`, `HighNodeMemory`, `NodeDiskFillingUp`, `NodeDiskFull`,
`NodeDown`, `HighNetworkErrorRate` — see [`../../docs/alerts.md`](../../docs/alerts.md).

## Scaling

One pod per node by design (DaemonSet) — nothing to scale. Resource limits
in `values.yaml` are per-pod and should be small (node-exporter is a thin
proc/sys reader, typically <50m CPU / 50Mi memory at idle).

## Troubleshooting

If a node is missing from dashboards, check the DaemonSet has a pod
scheduled there (`kubectl -n monitoring get pods -o wide -l app.kubernetes.io/name=prometheus-node-exporter`)
— taints without a matching toleration are the most common cause.

## References

- https://github.com/prometheus/node_exporter
