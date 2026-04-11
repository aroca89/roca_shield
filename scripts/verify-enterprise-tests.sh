#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERIFY_RUNTIME_DIR="${VERIFY_RUNTIME_DIR:-$ROOT_DIR/ops/verify/runtime}"
VERIFY_FIXTURES_DIR="${VERIFY_FIXTURES_DIR:-$ROOT_DIR/ops/verify/fixtures}"
OUT_DIR="$VERIFY_RUNTIME_DIR"
OUT_FILE="$OUT_DIR/test-execution.json"
ENTERPRISE_STATE_DIR="$VERIFY_RUNTIME_DIR/enterprise-state"
ENTERPRISE_STATUS_FILE="$ENTERPRISE_STATE_DIR/status.txt"

# shellcheck source=../lib/enterprise/gate.sh
source "$ROOT_DIR/lib/enterprise/gate.sh"

mkdir -p "$OUT_DIR"
mkdir -p "$VERIFY_FIXTURES_DIR/reports"
mkdir -p "$ENTERPRISE_STATE_DIR"

overlay_requested="${ENTERPRISE_OVERLAY:-true}"
overlay_available="false"
if declare -F enterprise_gate_run >/dev/null 2>&1; then
  overlay_available="true"
fi

if declare -F enterprise_state_resolve >/dev/null 2>&1; then
  enterprise_state_resolve "$overlay_requested" "$overlay_available"
else
  ENTERPRISE_STATE="disabled"
  ENTERPRISE_STATE_REMEDIATION=""
fi

{
  echo "state=${ENTERPRISE_STATE}"
  echo "overlay_requested=${overlay_requested}"
  echo "overlay_available=${overlay_available}"
  if [[ -n "${ENTERPRISE_STATE_REMEDIATION:-}" ]]; then
    echo "remediation=${ENTERPRISE_STATE_REMEDIATION}"
  fi
} > "$ENTERPRISE_STATUS_FILE"

mode="shellspec"
command_run="shellspec spec/enterprise"
fallback_evidence=""
fallback_scenario_matrix=""

has_shellspec="false"
has_make="false"
has_python3="false"
missing_tools=()

if command -v shellspec >/dev/null 2>&1; then
  has_shellspec="true"
else
  missing_tools+=("shellspec")
fi

if command -v make >/dev/null 2>&1; then
  has_make="true"
else
  missing_tools+=("make")
fi

if command -v python3 >/dev/null 2>&1; then
  has_python3="true"
else
  missing_tools+=("python3")
fi

missing_tools_csv=""
if [[ ${#missing_tools[@]} -gt 0 ]]; then
  missing_tools_csv="$(IFS=,; printf '%s' "${missing_tools[*]}")"
fi

runtime_path_mode="canonical"
runtime_path_warning=""
runtime_path_governance="ci-strict"

if [[ "$has_shellspec" == "true" && "$has_make" == "true" && "$has_python3" == "true" ]]; then
  (cd "$ROOT_DIR" && shellspec spec/enterprise)
else
  mode="deterministic-fallback"
  command_run="bash scripts/verify-quickwins-fallback.sh"
  runtime_path_mode="fallback"
  runtime_path_warning="toolchain_missing"
  runtime_path_governance="platform-governance"
  (cd "$ROOT_DIR" && VERIFY_RUNTIME_DIR="$VERIFY_RUNTIME_DIR" VERIFY_FIXTURES_DIR="$VERIFY_FIXTURES_DIR" VERIFY_FALLBACK_MISSING_TOOLS="$missing_tools_csv" bash scripts/verify-quickwins-fallback.sh)
  fallback_evidence="ops/verify/runtime/fallback/fallback-verification-evidence.json"
  fallback_scenario_matrix="ops/verify/runtime/fallback/fallback-scenario-matrix.json"
fi

cat > "$OUT_FILE" <<EOF
{
  "status": "passed",
  "mode": "$mode",
  "command": "$command_run",
  "runtime_path": {
    "mode": "$runtime_path_mode",
    "missing_tools": "$missing_tools_csv",
    "warning": "$runtime_path_warning",
    "governance_owner": "$runtime_path_governance"
  },
  "canonical_runtime_path": "shellspec + make + python3",
  "fallback_runtime_path": "deterministic quickwins checks",
  "fallback_evidence": "$fallback_evidence",
  "fallback_scenario_matrix": "$fallback_scenario_matrix"
}
EOF

echo "verify_test_mode=$mode"
echo "verify_test_execution=$OUT_FILE"
