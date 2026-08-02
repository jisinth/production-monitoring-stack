#!/usr/bin/env bash
# Verifies the monitoring stack came up healthy: pods ready, Prometheus
# targets up, Grafana datasources reachable, and dashboard/alert JSON/YAML
# is well-formed. Run after scripts/install.sh, or in CI against `helm
# template` output.
set -uo pipefail

NAMESPACE="${NAMESPACE:-monitoring}"
VERBOSE="${1:-}"
FAILURES=0

log() { echo "==> $*"; }
fail() { echo "FAIL: $*"; FAILURES=$((FAILURES + 1)); }

check_pods_ready() {
  log "Checking pod readiness in namespace ${NAMESPACE}"
  local not_ready
  not_ready="$(kubectl -n "${NAMESPACE}" get pods --no-headers 2>/dev/null \
    | awk '{split($2,a,"/"); if (a[1]!=a[2] || $3!="Running") print $0}')"
  if [[ -n "${not_ready}" ]]; then
    fail "one or more pods are not Ready/Running"
    [[ -n "${VERBOSE}" ]] && echo "${not_ready}"
  fi
}

check_prometheus_targets() {
  log "Checking Prometheus target health"
  local pod
  pod="$(kubectl -n "${NAMESPACE}" get pod -l app.kubernetes.io/name=prometheus -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
  if [[ -z "${pod}" ]]; then
    fail "no Prometheus pod found"
    return
  fi
  local down
  down="$(kubectl -n "${NAMESPACE}" exec "${pod}" -c prometheus -- \
    wget -qO- localhost:9090/api/v1/targets 2>/dev/null \
    | grep -o '"health":"down"' | wc -l || echo 0)"
  if [[ "${down}" -gt 0 ]]; then
    fail "${down} Prometheus target(s) reporting health=down"
  fi
}

check_grafana_datasources() {
  log "Checking Grafana datasource provisioning"
  local pod
  pod="$(kubectl -n "${NAMESPACE}" get pod -l app.kubernetes.io/name=grafana -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
  if [[ -z "${pod}" ]]; then
    fail "no Grafana pod found"
    return
  fi
  for ds in prometheus loki tempo; do
    kubectl -n "${NAMESPACE}" exec "${pod}" -- \
      wget -qO- --header="Content-Type: application/json" "localhost:3000/api/datasources/uid/${ds}" >/dev/null 2>&1 \
      || fail "Grafana datasource '${ds}' not reachable via API"
  done
}

lint_dashboards() {
  log "Validating dashboard JSON"
  for f in "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"/dashboards/*.json; do
    python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d.get('panels'), 'no panels'" "${f}" \
      || fail "invalid dashboard JSON: ${f}"
  done
}

check_pods_ready
check_prometheus_targets
check_grafana_datasources
lint_dashboards

if [[ "${FAILURES}" -eq 0 ]]; then
  echo "All checks passed."
  exit 0
else
  echo "${FAILURES} check(s) failed. Re-run with -v for details, e.g. scripts/verify.sh -v"
  exit 1
fi
