#!/usr/bin/env bash

# shellcheck shell=bash

enterprise_rulepack_for_file() {
  local file="$1"
  local lower
  lower=$(printf '%s' "$file" | tr '[:upper:]' '[:lower:]')

  case "$lower" in
    *.xaml) echo "uipath" ;;
    *.json) echo "json" ;;
    *.py) echo "python" ;;
    *.md) echo "markdown" ;;
    *) echo "generic" ;;
  esac
}

enterprise_scan_single_file() {
  local file="$1"
  local mode="$2"
  local rulepack
  rulepack=$(enterprise_rulepack_for_file "$file")

  # Generic fallback should never crash for unknown extensions.
  if [[ ! -f "$file" ]]; then
    return 0
  fi

  case "$rulepack" in
    json)
      if grep -qi '"password"' "$file"; then
        echo "JSON-SEC-001|WARNING|$file|1|Potential secret field detected|json-validator|rulepacks/json#JSON-SEC-001"
      fi
      ;;
    python)
      if grep -q 'except:' "$file"; then
        echo "PY-ERR-001|WARNING|$file|1|Bare except detected|python-validator|rulepacks/python#PY-ERR-001"
      fi
      ;;
    markdown)
      if grep -q 'FIXME' "$file"; then
        echo "MD-QUAL-001|SUGGESTION|$file|1|FIXME marker found|markdown-validator|rulepacks/markdown#MD-QUAL-001"
      fi
      ;;
  esac

  # Cross-rule sentinel for deterministic tests/evidence.
  if grep -q 'AHS_CRITICAL' "$file"; then
    echo "GEN-CRIT-001|CRITICAL|$file|1|Critical sentinel marker found|generic-validator|rulepacks/generic#GEN-CRIT-001"
  fi

  if [[ "$mode" == "pre-commit" ]] && grep -q 'TODO' "$file"; then
    echo "GEN-TODO-001|SUGGESTION|$file|1|TODO marker found|generic-validator|rulepacks/generic#GEN-TODO-001"
  fi
}

enterprise_scan_files() {
  local files="$1"
  local mode="$2"

  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    enterprise_scan_single_file "$file" "$mode"
  done <<< "$files"
}
