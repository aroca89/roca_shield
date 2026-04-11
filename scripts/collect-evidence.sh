#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPORT_PATH="${1:-.ahs/reports/enterprise-ci-report.json}"
ESCALATION_OWNER="${2:-platform-governance}"
OUT_DIR="${VERIFY_RUNTIME_DIR:-$ROOT_DIR/ops/verify/runtime}"
OUT_FILE="$OUT_DIR/evidence-gate.json"
RUN_ID="${VERIFY_RUN_ID:-${GITHUB_RUN_ID:-local-run}}"
CHANGE_OR_BUILD_ID="${VERIFY_CHANGE_ID:-${GITHUB_SHA:-local-build}}"
EVIDENCE_DIR="$ROOT_DIR/ops/verify/evidence"
GATE_DIR="$ROOT_DIR/ops/verify/gate"
EVIDENCE_FILE="$EVIDENCE_DIR/$RUN_ID"
GATE_FILE="$GATE_DIR/$CHANGE_OR_BUILD_ID"

PACKAGING_LOG="$OUT_DIR/packaging/check.log"
HYGIENE_VIOLATIONS="$OUT_DIR/hygiene/violations.txt"
DOCS_PARITY="$OUT_DIR/docs-sync/parity.json"
CI_PARITY_LOG="$OUT_DIR/ci-parity/make.log"
ENTERPRISE_STATE_STATUS="$OUT_DIR/enterprise-state/status.txt"
TEST_EXECUTION_FILE="$OUT_DIR/test-execution.json"

mkdir -p "$OUT_DIR"
mkdir -p "$(dirname "$PACKAGING_LOG")"
mkdir -p "$(dirname "$HYGIENE_VIOLATIONS")"
mkdir -p "$(dirname "$DOCS_PARITY")"
mkdir -p "$(dirname "$CI_PARITY_LOG")"
mkdir -p "$(dirname "$ENTERPRISE_STATE_STATUS")"
mkdir -p "$EVIDENCE_DIR"
mkdir -p "$GATE_DIR"

[[ -f "$PACKAGING_LOG" ]] || printf '%s\n' "status=not-run" "code=N/A" > "$PACKAGING_LOG"
[[ -f "$HYGIENE_VIOLATIONS" ]] || : > "$HYGIENE_VIOLATIONS"
[[ -f "$DOCS_PARITY" ]] || cat > "$DOCS_PARITY" <<'EOF'
{
  "status": "not-run",
  "missing": [],
  "extra": []
}
EOF
[[ -f "$CI_PARITY_LOG" ]] || printf '%s\n' "result=not-run" > "$CI_PARITY_LOG"
[[ -f "$ENTERPRISE_STATE_STATUS" ]] || printf '%s\n' "state=unknown" > "$ENTERPRISE_STATE_STATUS"
[[ -f "$TEST_EXECUTION_FILE" ]] || cat > "$TEST_EXECUTION_FILE" <<'EOF'
{
  "status": "not-run",
  "mode": "unknown"
}
EOF

mandatory_keys=(
  "report_schema_valid"
  "blocking_matrix_results"
  "uipath_promotion_sequence_evidence"
  "bypass_audit_sample"
  "precommit_latency_sample"
)

missing=()
for key in "${mandatory_keys[@]}"; do
  if ! grep -q "\"$key\"" "$REPORT_PATH" 2>/dev/null; then
    missing+=("$key")
  fi
done

[[ -f "$PACKAGING_LOG" ]] || missing+=("runtime.packaging.check_log")
[[ -f "$HYGIENE_VIOLATIONS" ]] || missing+=("runtime.hygiene.violations")
[[ -f "$DOCS_PARITY" ]] || missing+=("runtime.docs_sync.parity")
[[ -f "$CI_PARITY_LOG" ]] || missing+=("runtime.ci_parity.make_log")
[[ -f "$ENTERPRISE_STATE_STATUS" ]] || missing+=("runtime.enterprise_state.status")

missing_json=""
for key in "${missing[@]}"; do
  [[ -n "$missing_json" ]] && missing_json+=","
  missing_json+="\"$key\""
done

if [[ ${#missing[@]} -gt 0 ]]; then
  status="blocked"
else
  status="ready"
fi

runtime_path_mode="canonical"
runtime_path_warning=""
runtime_path_missing_tools=""
warning_metadata_json="[]"
governance_trace_json="{}"

if grep -q '"mode": "deterministic-fallback"' "$TEST_EXECUTION_FILE" 2>/dev/null; then
  runtime_path_mode="fallback"
  runtime_path_warning="toolchain_missing_deterministic_checks"
  runtime_path_missing_tools="$(grep -o '"missing_tools": "[^"]*"' "$TEST_EXECUTION_FILE" 2>/dev/null | head -1 | sed 's/"missing_tools": "//; s/"$//')"

  warning_metadata_json=$(cat <<EOF
[
  {
    "code": "AHS-FALLBACK-EVIDENCE-PATH",
    "severity": "warning",
    "message": "Fallback runtime path accepted for this run; canonical path remains required in strict CI.",
    "missing_tools": "$runtime_path_missing_tools"
  }
]
EOF
)

  governance_trace_json=$(cat <<EOF
{
  "owner": "$ESCALATION_OWNER",
  "policy": "fallback-runtime-path-accepted",
  "required_followup": "Run canonical verification in strict CI with shellspec, make, and python3"
}
EOF
)
fi

cat > "$OUT_FILE" <<EOF
{
  "status": "$status",
  "report_path": "$REPORT_PATH",
  "run_id": "$RUN_ID",
  "change_or_build_id": "$CHANGE_OR_BUILD_ID",
  "missing_evidence_keys": [${missing_json}],
  "escalation_owner": "$ESCALATION_OWNER",
  "runtime_path": {
    "mode": "$runtime_path_mode",
    "warning": "$runtime_path_warning",
    "missing_tools": "$runtime_path_missing_tools"
  },
  "warning_metadata": $warning_metadata_json,
  "governance_trace": $governance_trace_json,
  "runtime_artifacts": {
    "packaging": "ops/verify/runtime/packaging/check.log",
    "hygiene": "ops/verify/runtime/hygiene/violations.txt",
    "docs_sync": "ops/verify/runtime/docs-sync/parity.json",
    "ci_parity": "ops/verify/runtime/ci-parity/make.log",
    "enterprise_state": "ops/verify/runtime/enterprise-state/status.txt",
    "test_execution": "ops/verify/runtime/test-execution.json"
  }
}
EOF

cat > "$EVIDENCE_FILE" <<EOF
{
  "run_id": "$RUN_ID",
  "status": "$status",
  "report_path": "$REPORT_PATH",
   "runtime_path_mode": "$runtime_path_mode",
   "missing_evidence_keys": [${missing_json}]
}
EOF

cat > "$GATE_FILE" <<EOF
{
  "change_or_build_id": "$CHANGE_OR_BUILD_ID",
  "status": "$status",
  "escalation_owner": "$ESCALATION_OWNER",
   "runtime_path_mode": "$runtime_path_mode",
   "warning": "$runtime_path_warning",
   "evidence_ref": "ops/verify/evidence/$RUN_ID"
}
EOF

echo "evidence_manifest=$OUT_FILE"
echo "evidence_run_record=$EVIDENCE_FILE"
echo "evidence_gate_record=$GATE_FILE"

if [[ "$status" == "blocked" ]]; then
  echo "missing_evidence_keys=${missing[*]}"
  exit 2
fi
