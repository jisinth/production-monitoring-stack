# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-08-02

### Added
- Initial release of the monitoring stack: Prometheus, Grafana, Alertmanager.
- Helm values for `kube-prometheus-stack`-compatible deployment.
- ServiceMonitors, PrometheusRules, recording rules, and alert rules for
  CPU, memory, disk, pod crash-loops, ingress, SSL expiry, and network errors.
- Eight production dashboards: cluster overview, nodes, pods, deployments,
  ingress, network, storage, and application metrics.
- Logging stack: Loki + Promtail (with a Fluent Bit alternative).
- Tracing stack: Tempo + OpenTelemetry Collector.
- Umbrella Helm chart (`helm/monitoring-stack`) to deploy the full platform
  in one release.
- GitHub Actions CI: Helm lint, YAML validation, kubeconform, and Trivy scan.
- Getting started, architecture, dashboards, alerts, troubleshooting, and
  roadmap documentation.

[Unreleased]: https://github.com/jisinth/production-monitoring-stack/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/jisinth/production-monitoring-stack/releases/tag/v1.0.0
