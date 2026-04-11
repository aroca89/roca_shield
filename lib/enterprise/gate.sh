#!/usr/bin/env bash

# shellcheck shell=bash

# shellcheck source=lib/enterprise/rules_engine.sh
source "$(dirname "${BASH_SOURCE[0]}")/rules_engine.sh"
# shellcheck source=lib/enterprise/bypass.sh
source "$(dirname "${BASH_SOURCE[0]}")/bypass.sh"
# shellcheck source=lib/enterprise/report.sh
source "$(dirname "${BASH_SOURCE[0]}")/report.sh"
# shellcheck source=lib/enterprise/validators/uipath_promotion.sh
source "$(dirname "${BASH_SOURCE[0]}")/validators/uipath_promotion.sh"

enterprise_now_ms() {
  if date +%s%3N >/dev/null 2>&1; then
    date +%s%3N
    return 0
  fi
  echo "$(( $(date +%s) * 1000 ))"
}

enterprise_count_files() {
  local files="$1"
  local count=0
  while IFS= read -r file; do
    [[ -n "$file" ]] && count=$((count + 1))
  done <<< "$files"
  echo "$count"
}

enterprise_count_severity() {
  local findings="$1"
  local severity="$2"
  grep -c "|${severity}|" <<< "$findings" 2>/dev/null || true
}

enterprise_default_report_path() {
  local run_id="$1"
  echo ".ahs/reports/enterprise-${run_id}.json"
}

enterprise_is_truthy() {
  case "$1" in
    true|TRUE|True|1|yes|YES|on|ON)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

enterprise_state_resolve() {
  local overlay_requested="$1"
  local overlay_available="$2"

  ENTERPRISE_STATE="disabled"
  ENTERPRISE_STATE_REMEDIATION=""

  if ! enterprise_is_truthy "$overlay_requested"; then
    ENTERPRISE_STATE="disabled"
    return 0
  fi

  if [[ "$overlay_available" == "true" ]]; then
    ENTERPRISE_STATE="enabled"
    return 0
  fi

  ENTERPRISE_STATE="misconfigured"
  ENTERPRISE_STATE_REMEDIATION="Falta lib/enterprise/** (ejecutá install.sh nuevamente o reinstalá con payload enterprise completo)."
  return 0
}

enterprise_gate_run() {
  local files="$1"
  local mode="$2"
  local report_path="$3"
  local bypass_file="$4"

  local started_ms
  started_ms=$(enterprise_now_ms)

  local run_id
  run_id="$(date +%Y%m%d%H%M%S)-$RANDOM"

  [[ -z "$mode" ]] && mode="pre-commit"
  [[ -z "$report_path" ]] && report_path=$(enterprise_default_report_path "$run_id")

  local validator_start_ms
  validator_start_ms=$(enterprise_now_ms)

  local findings=""
  local scan_findings
  scan_findings=$(enterprise_scan_files "$files" "$mode")
  findings="$scan_findings"

  ENTERPRISE_UIPATH_PROMOTION_EVIDENCE=""
  ENTERPRISE_UIPATH_PROMOTION_FINDINGS=""
  uipath_validate_promotion_sequence "$files"

  local promotion_findings
  promotion_findings="${ENTERPRISE_UIPATH_PROMOTION_FINDINGS:-}"
  if [[ -n "$promotion_findings" ]]; then
    findings="$findings"$'\n'"$promotion_findings"
  fi

  local validator_end_ms
  validator_end_ms=$(enterprise_now_ms)

  local critical_count
  local warning_count
  local suggestion_count
  critical_count=$(enterprise_count_severity "$findings" "CRITICAL")
  warning_count=$(enterprise_count_severity "$findings" "WARNING")
  suggestion_count=$(enterprise_count_severity "$findings" "SUGGESTION")

  enterprise_load_bypass_file "$bypass_file"
  local bypass_valid=false
  if enterprise_bypass_valid "$BYPASS_EXPIRY" "$BYPASS_REASON_CODE" "$BYPASS_APPROVER_ID" "$BYPASS_TICKET_ID" "$BYPASS_SCOPE"; then
    bypass_valid=true
  fi

  local decision="success"
  if [[ "$mode" == "ci" && "$critical_count" -gt 0 ]]; then
    if [[ "$bypass_valid" == true ]]; then
      decision="bypassed"
    else
      decision="blocked"
    fi
  elif [[ "$warning_count" -gt 0 || "$suggestion_count" -gt 0 ]]; then
    decision="partial"
  fi

  enterprise_append_bypass_audit "$bypass_valid" "$decision" "$report_path"

  local files_scanned
  files_scanned=$(enterprise_count_files "$files")

  local ended_ms
  ended_ms=$(enterprise_now_ms)
  local total_ms=$((ended_ms - started_ms))
  local validators_ms=$((validator_end_ms - validator_start_ms))
  local io_ms=$((total_ms - validators_ms))

  local evidence_refs="blocking_matrix_results"
  if [[ -n "${ENTERPRISE_UIPATH_PROMOTION_EVIDENCE:-}" ]]; then
    evidence_refs+="${evidence_refs:+,}${ENTERPRISE_UIPATH_PROMOTION_EVIDENCE}"
  fi
  evidence_refs+="${evidence_refs:+,}precommit_latency_sample"
  evidence_refs+="${evidence_refs:+,}bypass_audit_sample"

  enterprise_write_report \
    "$report_path" \
    "$run_id" \
    "$mode" \
    "$decision" \
    "$files_scanned" \
    "$critical_count" \
    "$warning_count" \
    "$suggestion_count" \
    "$bypass_valid" \
    "$BYPASS_REASON_CODE" \
    "$BYPASS_TICKET_ID" \
    "$BYPASS_APPROVER_ID" \
    "$BYPASS_EXPIRY" \
    "$BYPASS_SCOPE" \
    "${ENTERPRISE_BYPASS_AUDIT_FILE:-}" \
    "$evidence_refs" \
    "$total_ms" \
    "$validators_ms" \
    "$io_ms" \
    "$findings"

  local report_schema_valid=false
  if enterprise_report_validate_schema "$report_path"; then
    report_schema_valid=true
    evidence_refs+="${evidence_refs:+,}report_schema_valid"

    enterprise_write_report \
      "$report_path" \
      "$run_id" \
      "$mode" \
      "$decision" \
      "$files_scanned" \
      "$critical_count" \
      "$warning_count" \
      "$suggestion_count" \
      "$bypass_valid" \
      "$BYPASS_REASON_CODE" \
      "$BYPASS_TICKET_ID" \
      "$BYPASS_APPROVER_ID" \
      "$BYPASS_EXPIRY" \
      "$BYPASS_SCOPE" \
      "${ENTERPRISE_BYPASS_AUDIT_FILE:-}" \
      "$evidence_refs" \
      "$total_ms" \
      "$validators_ms" \
      "$io_ms" \
      "$findings"
  fi

  # Exports for caller integration
  ENTERPRISE_GATE_DECISION="$decision"
  ENTERPRISE_REPORT_PATH="$report_path"
  ENTERPRISE_TIMING_MS="$total_ms"
  ENTERPRISE_EVIDENCE_REFS="$evidence_refs"
  ENTERPRISE_REPORT_SCHEMA_VALID="$report_schema_valid"

  echo "precommit_latency_sample=${total_ms}ms"

  if [[ "$decision" == "blocked" ]]; then
    return 1
  fi

  return 0
}
