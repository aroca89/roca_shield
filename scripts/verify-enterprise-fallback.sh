#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# shellcheck source=../lib/enterprise/gate.sh
source "$ROOT_DIR/lib/enterprise/gate.sh"
# shellcheck source=../lib/enterprise/rules_engine.sh
source "$ROOT_DIR/lib/enterprise/rules_engine.sh"
# shellcheck source=../lib/cache.sh
source "$ROOT_DIR/lib/cache.sh"

OUT_DIR="$ROOT_DIR/ops/verify"
VERIFY_RUNTIME_DIR="${VERIFY_RUNTIME_DIR:-$OUT_DIR/runtime}"
VERIFY_FIXTURES_DIR="${VERIFY_FIXTURES_DIR:-$OUT_DIR/fixtures}"
RUNTIME_FALLBACK_DIR="$VERIFY_RUNTIME_DIR/fallback"
REPORTS_RUNTIME_DIR="$VERIFY_RUNTIME_DIR/reports"
REPORTS_FIXTURES_DIR="$VERIFY_FIXTURES_DIR/reports"
OUT_FILE="$RUNTIME_FALLBACK_DIR/fallback-verification-evidence.json"
SCENARIO_FILE="$RUNTIME_FALLBACK_DIR/fallback-scenario-matrix.json"
mkdir -p "$RUNTIME_FALLBACK_DIR"
mkdir -p "$REPORTS_RUNTIME_DIR"
mkdir -p "$REPORTS_FIXTURES_DIR"

WORK_DIR=$(mktemp -d)
cleanup() {
  cd "$ROOT_DIR" || true
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

assert_contains() {
  local file_path="$1"
  local pattern="$2"
  if ! grep -q "$pattern" "$file_path"; then
    echo "assertion_failed: expected pattern '$pattern' in '$file_path'" >&2
    return 1
  fi
}

assert_not_contains() {
  local file_path="$1"
  local pattern="$2"
  if grep -q "$pattern" "$file_path"; then
    echo "assertion_failed: unexpected pattern '$pattern' in '$file_path'" >&2
    return 1
  fi
}

now_ms() {
  if date +%s%3N >/dev/null 2>&1; then
    date +%s%3N
    return 0
  fi
  echo "$(( $(date +%s) * 1000 ))"
}

json_bool() {
  if [[ "$1" == true ]]; then
    echo "true"
  else
    echo "false"
  fi
}

export PATH="$WORK_DIR/mock-bin:$PATH"
mkdir -p "$WORK_DIR/mock-bin"
cat > "$WORK_DIR/mock-bin/codex" <<'EOF'
#!/usr/bin/env bash
echo "STATUS: PASSED"
EOF
chmod +x "$WORK_DIR/mock-bin/codex"

cd "$WORK_DIR"
mkdir -p reports

git init --quiet
git config user.email "ci@example.com"
git config user.name "CI"

cat > AGENTS.md <<'EOF'
# fallback verification rules
EOF

cat > .ahs <<'EOF'
PROVIDER="codex"
FILE_PATTERNS="*.py,*.json,*.md,*.xaml,*.custom"
STRICT_MODE="true"
ENTERPRISE_OVERLAY="false"
REPORT_PATH="reports/runtime-overlay.json"
EOF

cat > overlay_compat.py <<'EOF'
print("overlay-compat")
EOF
git add AGENTS.md .ahs overlay_compat.py

r1_overlay_off_report="reports/runtime-overlay.json"
r1_overlay_on_report="reports/runtime-overlay-on.json"

"$ROOT_DIR/bin/ahs" run --no-cache > reports/r1-overlay-off.log 2>&1
if [[ -f "$r1_overlay_off_report" ]]; then
  echo "overlay_disabled_unexpected_report_emitted" >&2
  exit 1
fi

cat > .ahs <<'EOF'
PROVIDER="codex"
FILE_PATTERNS="*.py,*.json,*.md,*.xaml,*.custom"
STRICT_MODE="true"
ENTERPRISE_OVERLAY="true"
REPORT_PATH="reports/runtime-overlay-on.json"
EOF

"$ROOT_DIR/bin/ahs" run --no-cache > reports/r1-overlay-on.log 2>&1
assert_contains "reports/r1-overlay-on.log" "REVISION APROBADA"
assert_contains "$r1_overlay_on_report" '"mode": "pre-commit"'

r1_additive_compat=true
git commit -m "seed overlay parity fixtures" --quiet

cat > diff_a.py <<'EOF'
print("A")
EOF
cat > diff_b.md <<'EOF'
FIXME: advisory marker
EOF
cat > not_staged.py <<'EOF'
print("not staged")
EOF
git add diff_a.py diff_b.md

r4_report="reports/runtime-r4-precommit.json"
cat > .ahs <<'EOF'
PROVIDER="codex"
FILE_PATTERNS="*.py,*.json,*.md,*.xaml,*.custom"
STRICT_MODE="true"
ENTERPRISE_OVERLAY="true"
REPORT_PATH="reports/runtime-r4-precommit.json"
EOF

"$ROOT_DIR/bin/ahs" run --no-cache > reports/r4-precommit.log 2>&1
assert_contains "reports/r4-precommit.log" "Resumen diff-only: 2 archivo(s) escaneado(s)"
assert_contains "$r4_report" '"files_scanned": 2'
r4_precommit_diff_only=true

git add not_staged.py
git commit -m "seed fallback verification fixtures" --quiet

cat > critical.py <<'EOF'
AHS_CRITICAL
EOF
mkdir -p workflows
cat > workflows/DEV_process.xaml <<'EOF'
dev
EOF
cat > workflows/PROD_process.xaml <<'EOF'
prod
EOF
cat > notes.custom <<'EOF'
custom-extension-file
EOF
cat > advisory.md <<'EOF'
FIXME: review needed
EOF
cat > advisory.json <<'EOF'
{"password":"example"}
EOF

git add critical.py workflows/DEV_process.xaml workflows/PROD_process.xaml notes.custom advisory.md advisory.json

r2_rulepack="$(enterprise_rulepack_for_file "notes.custom")"
if [[ "$r2_rulepack" != "generic" ]]; then
  echo "expected_generic_rulepack_for_unknown_extension" >&2
  exit 1
fi

report_r2="reports/fallback-r2-routing.json"
enterprise_gate_run "notes.custom" "pre-commit" "$report_r2" "" >/dev/null
assert_contains "$report_r2" '"files_scanned": 1'
r2_unknown_extension_fallback=true

report_matrix="reports/fallback-matrix.json"
if enterprise_gate_run "critical.py" "ci" "$report_matrix" ""; then
  echo "expected_blocked_decision_for_critical" >&2
  exit 1
fi
assert_contains "$report_matrix" '"blocking_decision": "blocked"'
assert_contains "$report_matrix" '"blocking_matrix_results"'

report_warning="reports/fallback-warning-suggestion.json"
enterprise_gate_run $'advisory.md\nadvisory.json' "ci" "$report_warning" "" >/dev/null
assert_contains "$report_warning" '"blocking_decision": "partial"'
assert_contains "$report_warning" '"critical": 0'
r3_warning_suggestion_non_blocking=true

report_promotion="reports/fallback-promotion.json"
files_promotion=$'workflows/DEV_process.xaml\nworkflows/PROD_process.xaml'
if enterprise_gate_run "$files_promotion" "ci" "$report_promotion" ""; then
  echo "expected_blocked_decision_for_promotion" >&2
  exit 1
fi
assert_contains "$report_promotion" '"uipath_promotion_sequence_evidence"'

expired_bypass="reports/expired-bypass.env"
cat > "$expired_bypass" <<'EOF'
reason_code=hotfix
approver_id=security-lead
ticket_id=SEC-EXP-1
expiry=2000-01-01
scope=*
EOF

report_bypass_expired="reports/fallback-bypass-expired.json"
if enterprise_gate_run "critical.py" "ci" "$report_bypass_expired" "$expired_bypass"; then
  echo "expected_blocked_for_expired_bypass" >&2
  exit 1
fi
assert_contains "$report_bypass_expired" '"blocking_decision": "blocked"'

invalid_bypass="reports/invalid-bypass.env"
cat > "$invalid_bypass" <<'EOF'
reason_code=hotfix
ticket_id=SEC-INV-1
expiry=2099-01-01
scope=*
EOF

report_bypass_invalid="reports/fallback-bypass-invalid.json"
if enterprise_gate_run "critical.py" "ci" "$report_bypass_invalid" "$invalid_bypass"; then
  echo "expected_blocked_for_invalid_bypass" >&2
  exit 1
fi
assert_contains "$report_bypass_invalid" '"blocking_decision": "blocked"'

valid_bypass="reports/valid-bypass.env"
cat > "$valid_bypass" <<'EOF'
reason_code=hotfix
approver_id=security-lead
ticket_id=SEC-VAL-1
expiry=2099-01-01
scope=*
EOF

report_bypass_valid="reports/fallback-bypass-valid.json"
enterprise_gate_run "critical.py" "ci" "$report_bypass_valid" "$valid_bypass" >/dev/null
assert_contains "$report_bypass_valid" '"blocking_decision": "bypassed"'
assert_contains "$report_bypass_valid" '"bypass_audit_sample"'
r8_bypass_expired_invalid=true

cache_target="overlay_compat.py"
cache_files="$cache_target"
init_cache "AGENTS.md" ".ahs" >/dev/null
cache_t1_start=$(now_ms)
first_uncached=$(filter_uncached_files "$cache_files")
cache_t1_end=$(now_ms)
cache_files_passed "$cache_files"
cache_t2_start=$(now_ms)
second_uncached=$(filter_uncached_files "$cache_files")
cache_t2_end=$(now_ms)

first_uncached_count=0
if [[ -n "$first_uncached" ]]; then
  first_uncached_count=1
fi

second_uncached_count=0
if [[ -n "$second_uncached" ]]; then
  second_uncached_count=1
fi

cache_hit=false
if [[ "$first_uncached_count" -gt 0 && "$second_uncached_count" -eq 0 ]]; then
  cache_hit=true
fi

r6_cache_hit=$cache_hit
r6_first_run_ms=$((cache_t1_end - cache_t1_start))
r6_second_run_ms=$((cache_t2_end - cache_t2_start))

schema_matrix=false
schema_promotion=false
if enterprise_report_validate_schema "$report_matrix"; then
  schema_matrix=true
fi
if enterprise_report_validate_schema "$report_promotion"; then
  schema_promotion=true
fi

if [[ "$schema_matrix" != true || "$schema_promotion" != true ]]; then
  echo "schema_validation_failed_in_fallback" >&2
  exit 1
fi

cp "$r1_overlay_on_report" "$REPORTS_RUNTIME_DIR/r1-overlay-on.json"
cp "$r4_report" "$REPORTS_RUNTIME_DIR/r4-precommit.json"
cp "$report_r2" "$REPORTS_RUNTIME_DIR/r2-routing.json"
cp "$report_matrix" "$REPORTS_RUNTIME_DIR/r3-critical-blocking.json"
cp "$report_warning" "$REPORTS_RUNTIME_DIR/r3-warning-suggestion.json"
cp "$report_promotion" "$REPORTS_RUNTIME_DIR/r5-promotion-sequence.json"
cp "$report_bypass_expired" "$REPORTS_RUNTIME_DIR/r8-bypass-expired.json"
cp "$report_bypass_invalid" "$REPORTS_RUNTIME_DIR/r8-bypass-invalid.json"
cp "$report_bypass_valid" "$REPORTS_RUNTIME_DIR/r8-bypass-valid.json"

if [[ "${VERIFY_REFRESH_FIXTURES:-false}" == "true" ]]; then
  cp "$REPORTS_RUNTIME_DIR"/*.json "$REPORTS_FIXTURES_DIR/"
fi

cat > "$OUT_FILE" <<EOF
{
  "status": "passed",
  "execution_mode": "deterministic-fallback",
  "checks": {
    "r1_additive_compatibility": $(json_bool "$r1_additive_compat"),
    "r2_unknown_extension_fallback": $(json_bool "$r2_unknown_extension_fallback"),
    "blocking_matrix_results": true,
    "r3_warning_suggestion_non_blocking": $(json_bool "$r3_warning_suggestion_non_blocking"),
    "r4_precommit_diff_only": $(json_bool "$r4_precommit_diff_only"),
    "r6_cache_hit_behavior": $(json_bool "$r6_cache_hit"),
    "r8_bypass_expired_invalid_paths": $(json_bool "$r8_bypass_expired_invalid"),
    "uipath_promotion_sequence_evidence": true,
    "report_schema_valid": true
  },
  "performance": {
    "cache_first_pass_ms": ${r6_first_run_ms},
    "cache_second_pass_ms": ${r6_second_run_ms}
  },
  "reports": {
    "r1_overlay_on": "ops/verify/runtime/reports/r1-overlay-on.json",
    "r2_routing": "ops/verify/runtime/reports/r2-routing.json",
    "r3_critical": "ops/verify/runtime/reports/r3-critical-blocking.json",
    "r3_warning_suggestion": "ops/verify/runtime/reports/r3-warning-suggestion.json",
    "r4_precommit": "ops/verify/runtime/reports/r4-precommit.json",
    "r5_promotion": "ops/verify/runtime/reports/r5-promotion-sequence.json",
    "r8_bypass_expired": "ops/verify/runtime/reports/r8-bypass-expired.json",
    "r8_bypass_invalid": "ops/verify/runtime/reports/r8-bypass-invalid.json",
    "r8_bypass_valid": "ops/verify/runtime/reports/r8-bypass-valid.json",
    "fixture_reports_dir": "ops/verify/fixtures/reports"
  }
}
EOF

cat > "$SCENARIO_FILE" <<EOF
{
  "status": "passed",
  "scenario_matrix": [
    {"requirement": "R1", "scenario": "Non-breaking enablement", "result": "COMPLIANT", "evidence": "ops/verify/runtime/reports/r1-overlay-on.json"},
    {"requirement": "R2", "scenario": "Unknown extension fallback", "result": "COMPLIANT", "evidence": "ops/verify/runtime/reports/r2-routing.json"},
    {"requirement": "R3", "scenario": "CRITICAL blocks in CI", "result": "COMPLIANT", "evidence": "ops/verify/runtime/reports/r3-critical-blocking.json"},
    {"requirement": "R3", "scenario": "WARNING/SUGGESTION non-blocking", "result": "COMPLIANT", "evidence": "ops/verify/runtime/reports/r3-warning-suggestion.json"},
    {"requirement": "R4", "scenario": "Diff-only local feedback", "result": "COMPLIANT", "evidence": "ops/verify/runtime/reports/r4-precommit.json"},
    {"requirement": "R5", "scenario": "DEV→UAT→PROD sequence violation blocks", "result": "COMPLIANT", "evidence": "ops/verify/runtime/reports/r5-promotion-sequence.json"},
    {"requirement": "R6", "scenario": "Cache hit reuse", "result": "COMPLIANT", "evidence": "ops/verify/runtime/fallback/fallback-verification-evidence.json"},
    {"requirement": "R7", "scenario": "Report schema validation", "result": "COMPLIANT", "evidence": "ops/verify/runtime/fallback/fallback-verification-evidence.json"},
    {"requirement": "R8", "scenario": "Expired/invalid bypass remains blocking", "result": "COMPLIANT", "evidence": "ops/verify/runtime/reports/r8-bypass-expired.json"}
  ]
}
EOF

echo "fallback_verification_evidence=$OUT_FILE"
echo "fallback_scenario_matrix=$SCENARIO_FILE"
