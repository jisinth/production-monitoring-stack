#!/usr/bin/env bash
# Uninstalls the monitoring stack. Does NOT delete PersistentVolumeClaims by
# default, so a re-install picks up existing metrics/logs/traces history.
# Pass --purge to also delete PVCs (irreversible - destroys stored data).
set -euo pipefail

NAMESPACE="${NAMESPACE:-monitoring}"
RELEASE="${RELEASE:-monitoring-stack}"
PURGE=false

for arg in "$@"; do
  case "${arg}" in
    --purge) PURGE=true ;;
  esac
done

echo "==> Uninstalling ${RELEASE} from ${NAMESPACE}"
helm uninstall "${RELEASE}" -n "${NAMESPACE}" || true

if [[ "${PURGE}" == "true" ]]; then
  echo "==> --purge set: deleting PersistentVolumeClaims in ${NAMESPACE}"
  read -r -p "This permanently deletes stored metrics/logs/traces. Type 'yes' to continue: " confirm
  if [[ "${confirm}" == "yes" ]]; then
    kubectl -n "${NAMESPACE}" delete pvc -l "app.kubernetes.io/instance=${RELEASE}"
  else
    echo "Aborted PVC deletion."
  fi
else
  echo "==> PVCs left in place. Re-run with --purge to delete stored data as well."
fi
