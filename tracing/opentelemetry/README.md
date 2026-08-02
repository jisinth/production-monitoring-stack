# OpenTelemetry

## Overview

The OpenTelemetry Collector sits between instrumented applications and
Tempo: it receives spans over OTLP (gRPC/HTTP), batches them, and forwards
to Tempo — decoupling app instrumentation from the tracing backend, so
switching backends later doesn't require re-instrumenting every service.

## Architecture

```
Application
     │
     ▼
OpenTelemetry
     │
     ▼
   Tempo
     │
     ▼
 Grafana
```

## Installation

As part of the umbrella chart, or standalone:
```bash
helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts
helm install otel-collector open-telemetry/opentelemetry-collector \
  -n monitoring -f otel-collector.yaml
```

For automatic instrumentation (no code changes in supported languages),
install the OpenTelemetry Operator separately and apply an
`Instrumentation` CR — out of scope for this repo's default install, see
References.

## Configuration

`otel-collector.yaml` — receivers (`otlp` over gRPC `:4317` and HTTP
`:4318`), a `batch` processor (reduces the number of export calls to Tempo),
a `memory_limiter` (protects the collector itself from unbounded queueing
under load), and two exporters: `otlp/tempo` (the real destination) and
`logging` (debug-only, prints spans to collector logs — useful when
diagnosing "traces not showing up" per
`docs/troubleshooting.md#traces-not-appearing-in-grafana`).

## Instrumenting an application

Point your app's OTel SDK at the collector's Service:
```
OTEL_EXPORTER_OTLP_ENDPOINT=http://otel-collector.monitoring.svc:4317
```

See `examples/sample-app/` for a minimal Python app doing exactly this
alongside Prometheus metrics.

## Dashboards / Alert Rules

None directly — the Collector exposes its own health metrics
(`otelcol_receiver_accepted_spans_total`,
`otelcol_exporter_send_failed_spans_total`) on `:8888/metrics`, scraped via
the ServiceMonitor in `otel-collector.yaml`; alert on
`otelcol_exporter_send_failed_spans_total` rate if you want to catch the
collector silently dropping spans.

## Scaling

Stateless — run multiple replicas behind a Service and let clients
round-robin. For very high span volume, split into a per-node "agent" tier
(DaemonSet, `otlp` receiver only) forwarding to a central "gateway" tier
(Deployment, does the actual export to Tempo) rather than every app calling
a single collector Service directly.

## Troubleshooting

See [`../../docs/troubleshooting.md#tempo`](../../docs/troubleshooting.md#tempo).

## References

- https://opentelemetry.io/docs/collector/
- https://github.com/open-telemetry/opentelemetry-operator
