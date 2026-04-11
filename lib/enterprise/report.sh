#!/usr/bin/env bash

# shellcheck shell=bash

enterprise_json_escape() {
  local value="$1"
  value=${value//\\/\\\\}
  value=${value//\"/\\\"}
  value=${value//$'\n'/\\n}
  value=${value//$'\r'/}
  printf '%s' "$value"
}

enterprise_csv_to_json_array() {
  local csv="$1"
  local out=""
  local token

  IFS=',' read -ra tokens <<< "$csv"
  for token in "${tokens[@]}"; do
    token=$(printf '%s' "$token" | xargs)
    [[ -z "$token" ]] && continue
    [[ -n "$out" ]] && out+=" ,"
    out+="\"$(enterprise_json_escape "$token")\""
  done

  printf '[%s]' "$out"
}

enterprise_findings_to_json() {
  local findings="$1"
  local first=true

  printf '['
  while IFS= read -r finding; do
    [[ -z "$finding" ]] && continue
    IFS='|' read -r id severity file line message validator rule_ref <<< "$finding"

    if [[ "$first" == true ]]; then
      first=false
    else
      printf ','
    fi

    printf '{"id":"%s","severity":"%s","file":"%s","line":%s,"message":"%s","validator":"%s","rule_ref":"%s"}' \
      "$(enterprise_json_escape "$id")" \
      "$(enterprise_json_escape "$severity")" \
      "$(enterprise_json_escape "$file")" \
      "${line:-0}" \
      "$(enterprise_json_escape "$message")" \
      "$(enterprise_json_escape "$validator")" \
      "$(enterprise_json_escape "$rule_ref")"
  done <<< "$findings"
  printf ']'
}

enterprise_report_validate_schema() {
  local report_path="$1"

  [[ ! -f "$report_path" ]] && return 1

  local required=(
    '"run_id"'
    '"mode"'
    '"findings"'
    '"severity_totals"'
    '"blocking_decision"'
    '"files_scanned"'
    '"bypasses"'
    '"evidence_refs"'
  )

  local key
  for key in "${required[@]}"; do
    if ! grep -q "$key" "$report_path"; then
      return 1
    fi
  done

  return 0
}

enterprise_write_report() {
  local report_path="$1"
  local run_id="$2"
  local mode="$3"
  local blocking_decision="$4"
  local files_scanned="$5"
  local critical_count="$6"
  local warning_count="$7"
  local suggestion_count="$8"
  local bypass_valid="$9"
  local bypass_reason="${10}"
  local bypass_ticket="${11}"
  local bypass_approver="${12}"
  local bypass_expiry="${13}"
  local bypass_scope="${14}"
  local bypass_audit_record="${15}"
  local evidence_refs_csv="${16}"
  local timing_total_ms="${17}"
  local timing_validators_ms="${18}"
  local timing_io_ms="${19}"
  local findings="${20}"

  mkdir -p "$(dirname "$report_path")"

  local findings_json
  findings_json=$(enterprise_findings_to_json "$findings")
  local evidence_refs_json
  evidence_refs_json=$(enterprise_csv_to_json_array "$evidence_refs_csv")

  cat > "$report_path" <<EOF
{
  "schema_version": "1.0",
  "run_id": "$(enterprise_json_escape "$run_id")",
  "mode": "$(enterprise_json_escape "$mode")",
  "findings": $findings_json,
  "severity_totals": {
    "critical": ${critical_count:-0},
    "warning": ${warning_count:-0},
    "suggestion": ${suggestion_count:-0}
  },
  "blocking_decision": "$(enterprise_json_escape "$blocking_decision")",
  "files_scanned": ${files_scanned:-0},
  "bypasses": [
    {
      "valid": ${bypass_valid:-false},
      "reason_code": "$(enterprise_json_escape "$bypass_reason")",
      "ticket_id": "$(enterprise_json_escape "$bypass_ticket")",
      "approver_id": "$(enterprise_json_escape "$bypass_approver")",
      "expiry": "$(enterprise_json_escape "$bypass_expiry")",
      "scope": "$(enterprise_json_escape "$bypass_scope")",
      "audit_record": "$(enterprise_json_escape "$bypass_audit_record")"
    }
  ],
  "evidence_refs": $evidence_refs_json,
  "timing_ms": {
    "total": ${timing_total_ms:-0},
    "validators": ${timing_validators_ms:-0},
    "io": ${timing_io_ms:-0}
  }
}
EOF
}
