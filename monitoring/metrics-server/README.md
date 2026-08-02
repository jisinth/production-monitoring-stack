# metrics-server

## Overview

Provides the Kubernetes `metrics.k8s.io` API — powers `kubectl top
nodes`/`kubectl top pods` and is what the HorizontalPodAutoscaler reads for
CPU/memory-based scaling decisions. This is a *separate* metrics pipeline
from Prometheus: short-lived (no history, no storage), point-in-time only.

## Architecture

```
Kubelet
   │
   ▼
metrics-server
   │
   ▼
metrics.k8s.io API
   │
   ▼
kubectl top / HPA
```

## Installation

```bash
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm install metrics-server metrics-server/metrics-server \
  -n kube-system -f values.yaml
```

Most managed Kubernetes offerings (EKS, GKE, AKS) ship metrics-server
pre-installed — check before installing a second copy:
```bash
kubectl get apiservices v1beta1.metrics.k8s.io
```

## Configuration

`values.yaml` in this directory. On clusters with self-signed kubelet certs
(common on bare-metal/kind/k3d), you'll need
`args: ["--kubelet-insecure-tls"]` — already set here, remove it once
kubelet serving certs are properly signed.

## Dashboards

Not directly dashboarded here (Prometheus/node-exporter covers the same
ground with history) — metrics-server exists specifically so `kubectl top`
and HPA keep working independent of the Prometheus stack's availability.

## Alert Rules

None — if metrics-server is down, HPA stops scaling but nothing pages;
monitor via `kube_apiservice_status_condition` in kube-state-metrics if you
want an alert on the APIService itself going unavailable.

## Scaling

Single replica is standard; for HA add a second replica plus
`--enable-leader-election... ` is not needed (metrics-server is
stateless/idempotent per node) — just raise `replicas: 2` in `values.yaml`.

## Troubleshooting

`kubectl top nodes` returning `error: metrics not available yet` usually
means metrics-server hasn't completed its first scrape cycle (wait 1-2
minutes) or can't reach kubelets — check
`kubectl -n kube-system logs deploy/metrics-server` for TLS/connection
errors.

## References

- https://github.com/kubernetes-sigs/metrics-server
