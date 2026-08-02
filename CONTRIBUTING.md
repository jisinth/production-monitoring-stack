# Contributing

Thanks for considering a contribution to production-monitoring-stack.

## Ground rules

- Every PR that touches Helm values must pass `helm lint` (see `.github/workflows/ci.yaml`).
- Every YAML file must pass `yamllint` and, for Kubernetes manifests, `kubeconform`.
- Dashboards have one source of truth: raw Grafana JSON exports in
  `dashboards/*.json` — export with "Share > Export > Save to file", not
  "Copy JSON to clipboard", so the `__inputs`/`__requires` blocks stay
  consistent. Each one is mirrored into a ConfigMap-wrapped copy at
  `monitoring/grafana/dashboards/*.yaml` (same pattern as
  `monitoring/grafana/datasources/`) so Grafana's sidecar can actually load
  it — if you change one, regenerate the other.
- Alert rules live under `alerts/` (top-level, product-facing) and
  `monitoring/prometheus/prometheusrules/` (the actual `PrometheusRule` CRDs
  Prometheus loads). If you add one, add both.
- New modules need a `README.md` following the structure used by existing
  modules: Overview, Architecture, Installation, Configuration, Dashboards,
  Alert Rules, Scaling, Troubleshooting, References.

## Development workflow

1. Fork and clone the repo.
2. Make changes on a feature branch: `git checkout -b feat/my-change`.
3. Validate locally:
   ```bash
   scripts/verify.sh
   ```
4. Open a PR against `main`. CI must pass before merge.

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/) style
(`feat:`, `fix:`, `docs:`, `chore:`) — it drives the changelog.

## Reporting issues

Open a GitHub issue with:
- What you expected to happen.
- What actually happened (include `kubectl get pods -n monitoring` and
  relevant logs).
- Helm chart versions in use (`helm list -n monitoring`).

## Code of conduct

Be respectful, be constructive, assume good faith.
