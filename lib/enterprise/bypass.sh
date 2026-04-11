#!/usr/bin/env bash

# shellcheck shell=bash

enterprise_today_ymd() {
  date +%Y-%m-%d
}

enterprise_load_bypass_file() {
  local bypass_file="$1"

  BYPASS_REASON_CODE=""
  BYPASS_APPROVER_ID=""
  BYPASS_TICKET_ID=""
  BYPASS_EXPIRY=""
  BYPASS_SCOPE=""

  [[ -z "$bypass_file" || ! -f "$bypass_file" ]] && return 0

  # Expected format (dotenv-like):
  # reason_code=...
  # approver_id=...
  # ticket_id=...
  # expiry=YYYY-MM-DD
  # scope=glob-or-*
  while IFS='=' read -r key value; do
    case "$key" in
      reason_code) BYPASS_REASON_CODE="$value" ;;
      approver_id) BYPASS_APPROVER_ID="$value" ;;
      ticket_id) BYPASS_TICKET_ID="$value" ;;
      expiry) BYPASS_EXPIRY="$value" ;;
      scope) BYPASS_SCOPE="$value" ;;
    esac
  done < "$bypass_file"
}

enterprise_bypass_valid() {
  local expiry="$1"
  local reason="$2"
  local approver="$3"
  local ticket="$4"
  local scope="$5"

  [[ -z "$reason" || -z "$approver" || -z "$ticket" || -z "$expiry" || -z "$scope" ]] && return 1

  local today
  today=$(enterprise_today_ymd)
  [[ "$expiry" < "$today" ]] && return 1

  return 0
}

enterprise_append_bypass_audit() {
  local valid="$1"
  local decision="$2"
  local report_path="$3"

  local audit_dir="overlay/audit"
  mkdir -p "$audit_dir"

  local audit_file="$audit_dir/$(enterprise_today_ymd).jsonl"
  local ts
  ts=$(date -u +%Y-%m-%dT%H:%M:%SZ)

  printf '{"timestamp":"%s","valid":%s,"decision":"%s","reason_code":"%s","approver_id":"%s","ticket_id":"%s","expiry":"%s","scope":"%s","report":"%s"}\n' \
    "$ts" "$valid" "$decision" "$BYPASS_REASON_CODE" "$BYPASS_APPROVER_ID" "$BYPASS_TICKET_ID" "$BYPASS_EXPIRY" "$BYPASS_SCOPE" "$report_path" >> "$audit_file"

  ENTERPRISE_BYPASS_AUDIT_FILE="$audit_file"
}
