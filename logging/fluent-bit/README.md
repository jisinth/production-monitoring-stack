# Fluent Bit (Promtail alternative)

## Overview

A drop-in alternative to Promtail for shipping container logs to Loki.
Prefer this over Promtail if you already run Fluent Bit for other log
destinations (e.g. also shipping to Elasticsearch/S3) and want one agent
instead of two DaemonSets on every node — Fluent Bit's `loki` output plugin
ships to the same Loki instance in `logging/loki/`.

Not deployed by default (Promtail is the default shipper in this repo) — use
one or the other, not both, to avoid double-ingesting every log line.

## Architecture

Same as Promtail's:
```
Container Logs
      │
      ▼
 Fluent Bit
      │
      ▼
    Loki
```

## Installation

```bash
helm repo add fluent https://fluent.github.io/helm-charts
helm install fluent-bit fluent/fluent-bit -n monitoring -f values.yaml
```

## Configuration

`values.yaml` — `config.outputs` uses the `loki` output plugin pointed at
the same `loki-gateway` Service Promtail uses, with `Labels`/`LabelKeys`
tuned to produce the same label set (`namespace`, `pod`, `container`) so
existing dashboards/Explore queries don't need to change if you switch.

## Dashboards / Alert Rules

Same as [`../loki/README.md`](../loki/README.md) — Fluent Bit is purely a
shipper.

## Scaling

DaemonSet, same considerations as Promtail (see
[`../promtail/README.md#scaling`](../promtail/README.md#scaling)).

## Troubleshooting

`kubectl -n monitoring logs daemonset/fluent-bit` — look for
`[error] [output:loki:*]` entries, usually a reachability or label-parsing
config issue.

## References

- https://docs.fluentbit.io/manual/pipeline/outputs/loki
