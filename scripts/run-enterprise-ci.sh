#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERIFY_RUNTIME_DIR="${VERIFY_RUNTIME_DIR:-$ROOT_DIR/ops/verify/runtime}"
PACKAGING_DIR="$VERIFY_RUNTIME_DIR/packaging"
ENTERPRISE_STATE_DIR="$VERIFY_RUNTIME_DIR/enterprise-state"
PACKAGING_LOG="$PACKAGING_DIR/check.log"
ENTERPRISE_STATUS_FILE="$ENTERPRISE_STATE_DIR/status.txt"

mkdir -p "$PACKAGING_DIR"
mkdir -p "$ENTERPRISE_STATE_DIR"

# shellcheck source=../lib/enterprise/gate.sh
source "$ROOT_DIR/lib/enterprise/gate.sh"

changed_files="$(git diff --name-only --diff-filter=ACM HEAD~1..HEAD 2>/dev/null || true)"
if [[ -z "$changed_files" ]]; then
  changed_files="$(git ls-files)"
fi

export ENTERPRISE_OVERLAY=true
export OVERLAY_MODE=ci
export AHS_ENTERPRISE_REQUIRED=true

required_paths=(
  "lib/enterprise/gate.sh"
  "lib/enterprise/rules_engine.sh"
  "lib/enterprise/bypass.sh"
  "lib/enterprise/report.sh"
  "lib/enterprise/validators/uipath_promotion.sh"
  "lib/enterprise/schema/report.schema.json"
)

missing_paths=()
for rel in "${required_paths[@]}"; do
  if [[ ! -f "$ROOT_DIR/$rel" ]]; then
    missing_paths+=("$rel")
  fi
done

if [[ ${#missing_paths[@]} -gt 0 ]]; then
  {
    echo "status=failed"
    echo "code=EH-PKG-001"
    for rel in "${missing_paths[@]}"; do
      echo "missing_path=$rel"
    done
    echo "remediation=restaurar lib/enterprise/** en el paquete fuente"
  } > "$PACKAGING_LOG"

  {
    echo "state=misconfigured"
    echo "mode=ci"
    echo "remediation=restaurar lib/enterprise/** en el paquete fuente"
  } > "$ENTERPRISE_STATUS_FILE"

  echo "EH-PKG-001 enterprise payload incompleto"
  printf 'missing_path=%s\n' "${missing_paths[@]}"
  echo "remediation=restaurar lib/enterprise/** en el paquete fuente"
  exit 1
fi

{
  echo "status=passed"
  echo "code=OK"
  echo "validated_paths=${#required_paths[@]}"
} > "$PACKAGING_LOG"

if declare -F enterprise_state_resolve >/dev/null 2>&1; then
  enterprise_state_resolve "true" "true"
else
  ENTERPRISE_STATE="enabled"
  ENTERPRISE_STATE_REMEDIATION=""
fi

{
  echo "state=${ENTERPRISE_STATE:-enabled}"
  echo "mode=ci"
  if [[ -n "${ENTERPRISE_STATE_REMEDIATION:-}" ]]; then
    echo "remediation=${ENTERPRISE_STATE_REMEDIATION}"
  fi
} > "$ENTERPRISE_STATUS_FILE"

VERIFY_HYGIENE_STRICT="${VERIFY_HYGIENE_STRICT:-true}" \
  VERIFY_RUNTIME_DIR="$VERIFY_RUNTIME_DIR" \
  bash "$ROOT_DIR/scripts/verify-artifact-hygiene.sh"

REPORT_PATH="${REPORT_PATH:-.ahs/reports/enterprise-ci-report.json}"
BYPASS_FILE="${BYPASS_FILE:-}"

enterprise_gate_run "$changed_files" "ci" "$REPORT_PATH" "$BYPASS_FILE"

echo "enterprise_decision=${ENTERPRISE_GATE_DECISION:-unknown}"
echo "enterprise_report=${ENTERPRISE_REPORT_PATH:-$REPORT_PATH}"

if [[ "${ENTERPRISE_GATE_DECISION:-}" == "blocked" ]]; then
  exit 1
fi
