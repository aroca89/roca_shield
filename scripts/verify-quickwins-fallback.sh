#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERIFY_RUNTIME_DIR="${VERIFY_RUNTIME_DIR:-$ROOT_DIR/ops/verify/runtime}"
VERIFY_FALLBACK_DIR="$VERIFY_RUNTIME_DIR/fallback"
VERIFY_DOCS_PARITY_FILE="$VERIFY_RUNTIME_DIR/docs-sync/parity.json"
VERIFY_CI_PARITY_LOG="$VERIFY_RUNTIME_DIR/ci-parity/make.log"
OUT_FILE="$VERIFY_FALLBACK_DIR/fallback-verification-evidence.json"
SCENARIO_FILE="$VERIFY_FALLBACK_DIR/fallback-scenario-matrix.json"

# shellcheck source=../lib/enterprise/gate.sh
source "$ROOT_DIR/lib/enterprise/gate.sh"

mkdir -p "$VERIFY_FALLBACK_DIR"

json_bool() {
  if [[ "$1" == "true" ]]; then
    echo "true"
  else
    echo "false"
  fi
}

contains_required_file() {
  local rel_path="$1"
  [[ -f "$ROOT_DIR/$rel_path" ]]
}

contains_text() {
  local file_path="$1"
  local needle="$2"
  grep -Fq "$needle" "$file_path"
}

all_enterprise_payload_present=true
required_payload=(
  "lib/enterprise/gate.sh"
  "lib/enterprise/rules_engine.sh"
  "lib/enterprise/bypass.sh"
  "lib/enterprise/report.sh"
  "lib/enterprise/validators/uipath_promotion.sh"
  "lib/enterprise/schema/report.schema.json"
)
for rel in "${required_payload[@]}"; do
  if ! contains_required_file "$rel"; then
    all_enterprise_payload_present=false
    break
  fi
done

payload_missing_guardrail=false
if contains_text "$ROOT_DIR/install.sh" "EH-PKG-001" && contains_text "$ROOT_DIR/scripts/run-enterprise-ci.sh" "EH-PKG-001"; then
  payload_missing_guardrail=true
fi

runtime_hygiene_local=true
if ! contains_text "$ROOT_DIR/.gitignore" "ops/verify/runtime/**"; then
  runtime_hygiene_local=false
fi
if ! contains_text "$ROOT_DIR/.gitignore" "!ops/verify/fixtures/**"; then
  runtime_hygiene_local=false
fi

runtime_hygiene_ci_blocking=false
if contains_text "$ROOT_DIR/scripts/verify-artifact-hygiene.sh" "VERIFY_HYGIENE_STRICT" && contains_text "$ROOT_DIR/scripts/verify-artifact-hygiene.sh" "exit 1"; then
  runtime_hygiene_ci_blocking=true
fi

VERIFY_DOCS_SYNC_FORCE_FALLBACK=true bash "$ROOT_DIR/scripts/verify-docs-ci-sync.sh" >/dev/null
docs_sync_ok=false
if [[ -f "$VERIFY_DOCS_PARITY_FILE" ]] && grep -Eq '"status": "(ok|fallback-ok)"' "$VERIFY_DOCS_PARITY_FILE"; then
  docs_sync_ok=true
fi

VERIFY_CI_PARITY_FORCE_FALLBACK=true bash "$ROOT_DIR/scripts/verify-ci-parity.sh" >/dev/null
ci_parity_ok=false
if [[ -f "$VERIFY_CI_PARITY_LOG" ]] && grep -Fq "result=passed" "$VERIFY_CI_PARITY_LOG"; then
  ci_parity_ok=true
fi

enterprise_state_resolve "true" "false"
misconfigured_state_ok=false
if [[ "${ENTERPRISE_STATE:-}" == "misconfigured" ]] && [[ "${ENTERPRISE_STATE_REMEDIATION:-}" == *"lib/enterprise/**"* ]]; then
  misconfigured_state_ok=true
fi

missing_tools_raw="${VERIFY_FALLBACK_MISSING_TOOLS:-shellspec,make,python3}"

compliant_count=0
for flag in \
  "$all_enterprise_payload_present" \
  "$payload_missing_guardrail" \
  "$runtime_hygiene_local" \
  "$runtime_hygiene_ci_blocking" \
  "$docs_sync_ok" \
  "$ci_parity_ok" \
  "$misconfigured_state_ok"; do
  if [[ "$flag" == "true" ]]; then
    compliant_count=$((compliant_count + 1))
  fi
done

overall_status="passed"
if [[ "$compliant_count" -ne 7 ]]; then
  overall_status="failed"
fi

cat > "$OUT_FILE" <<EOF
{
  "status": "$overall_status",
  "execution_mode": "deterministic-fallback",
  "scope": "roca-shield-enterprise-hardening-quickwins",
  "runtime_path": {
    "mode": "fallback",
    "canonical_path": "shellspec + make + python3",
    "missing_tools": "$missing_tools_raw",
    "warning_code": "AHS-FALLBACK-QUICKWINS",
    "warning": "Se usaron chequeos deterministas por toolchain incompleto. Re-ejecutar ruta canónica en CI para verificación estricta.",
    "governance_owner": "platform-governance"
  },
  "checks": {
    "packaging_payload_present": $(json_bool "$all_enterprise_payload_present"),
    "packaging_payload_missing_guardrail": $(json_bool "$payload_missing_guardrail"),
    "runtime_hygiene_local_ignore": $(json_bool "$runtime_hygiene_local"),
    "runtime_hygiene_ci_blocking": $(json_bool "$runtime_hygiene_ci_blocking"),
    "docs_ci_parity": $(json_bool "$docs_sync_ok"),
    "make_ci_parity": $(json_bool "$ci_parity_ok"),
    "enterprise_state_misconfigured": $(json_bool "$misconfigured_state_ok")
  },
  "compliance": {
    "scenarios_total": 7,
    "scenarios_compliant": $compliant_count
  }
}
EOF

cat > "$SCENARIO_FILE" <<EOF
{
  "status": "$overall_status",
  "scenario_matrix": [
    {"requirement": "Enterprise install packaging integrity", "scenario": "Payload present", "result": "$( [[ "$all_enterprise_payload_present" == "true" ]] && echo COMPLIANT || echo FAILING )", "evidence": "ops/verify/runtime/fallback/fallback-verification-evidence.json"},
    {"requirement": "Enterprise install packaging integrity", "scenario": "Payload missing", "result": "$( [[ "$payload_missing_guardrail" == "true" ]] && echo COMPLIANT || echo FAILING )", "evidence": "install.sh, scripts/run-enterprise-ci.sh"},
    {"requirement": "Runtime artifact hygiene", "scenario": "Local runtime generation", "result": "$( [[ "$runtime_hygiene_local" == "true" ]] && echo COMPLIANT || echo FAILING )", "evidence": ".gitignore"},
    {"requirement": "Runtime artifact hygiene", "scenario": "CI policy breach", "result": "$( [[ "$runtime_hygiene_ci_blocking" == "true" ]] && echo COMPLIANT || echo FAILING )", "evidence": "scripts/verify-artifact-hygiene.sh"},
    {"requirement": "CI docs and template parity", "scenario": "Parity validation", "result": "$( [[ "$docs_sync_ok" == "true" ]] && echo COMPLIANT || echo FAILING )", "evidence": "ops/verify/runtime/docs-sync/parity.json"},
    {"requirement": "Makefile local/CI parity", "scenario": "Local parity execution", "result": "$( [[ "$ci_parity_ok" == "true" ]] && echo COMPLIANT || echo FAILING )", "evidence": "ops/verify/runtime/ci-parity/make.log"},
    {"requirement": "Enterprise UX state signal", "scenario": "Misconfigured enterprise", "result": "$( [[ "$misconfigured_state_ok" == "true" ]] && echo COMPLIANT || echo FAILING )", "evidence": "lib/enterprise/gate.sh"}
  ]
}
EOF

echo "quickwins_fallback_evidence=$OUT_FILE"
echo "quickwins_fallback_scenario_matrix=$SCENARIO_FILE"

if [[ "$overall_status" != "passed" ]]; then
  exit 1
fi
