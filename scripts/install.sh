#!/usr/bin/env bash
# Installs the full monitoring stack via the umbrella Helm chart.
# See docs/getting-started.md for prerequisites and per-module install
# instructions if you only want a subset.
set -euo pipefail

NAMESPACE="${NAMESPACE:-monitoring}"
RELEASE="${RELEASE:-monitoring-stack}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHART_DIR="${REPO_ROOT}/helm/monitoring-stack"

echo "==> Adding Helm repos"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null
helm repo add grafana https://grafana.github.io/helm-charts >/dev/null
helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts >/dev/null
helm repo update >/dev/null

echo "==> Building chart dependencies"
helm dependency build "${CHART_DIR}"

echo "==> Creating namespace '${NAMESPACE}' if missing"
kubectl get namespace "${NAMESPACE}" >/dev/null 2>&1 || kubectl create namespace "${NAMESPACE}"

if [[ -f "${REPO_ROOT}/monitoring/alertmanager/alertmanager.yaml" ]]; then
  echo "==> Applying Alertmanager routing config"
  # Substitutes ${SLACK_API_URL} etc. from the environment; leaves any unset
  # placeholder as-is rather than failing, so a first-time install without
  # notification secrets configured still succeeds (alerts just won't route
  # anywhere until you set them and re-run).
  envsubst < "${REPO_ROOT}/monitoring/alertmanager/alertmanager.yaml" > /tmp/alertmanager.yaml
  kubectl -n "${NAMESPACE}" create secret generic "alertmanager-${RELEASE}-kube-prom-alertmanager" \
    --from-file=alertmanager.yaml=/tmp/alertmanager.yaml \
    --dry-run=client -o yaml | kubectl apply -f -
  rm -f /tmp/alertmanager.yaml
fi

echo "==> Installing/upgrading ${RELEASE} in ${NAMESPACE}"
helm upgrade --install "${RELEASE}" "${CHART_DIR}" \
  -n "${NAMESPACE}" --create-namespace \
  --wait --timeout 10m

echo "==> Applying ServiceMonitors, PrometheusRules, and dashboards not templated by the umbrella chart"
kubectl apply -n "${NAMESPACE}" -f "${REPO_ROOT}/monitoring/prometheus/servicemonitors/"
kubectl apply -n "${NAMESPACE}" -f "${REPO_ROOT}/monitoring/prometheus/prometheusrules/"
kubectl apply -n "${NAMESPACE}" -f "${REPO_ROOT}/monitoring/grafana/datasources/"
kubectl apply -n "${NAMESPACE}" -f "${REPO_ROOT}/monitoring/grafana/dashboards/"

echo "==> Done. Run scripts/verify.sh to confirm everything is healthy."
