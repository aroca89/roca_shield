#!/usr/bin/env bash

# shellcheck shell=bash

uipath_validate_promotion_sequence() {
  local files="$1"
  local has_dev=false
  local has_uat=false
  local has_prod=false
  local findings=()

  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    local lower
    lower=$(printf '%s' "$file" | tr '[:upper:]' '[:lower:]')

    [[ "$lower" == *"dev"* ]] && has_dev=true
    [[ "$lower" == *"uat"* ]] && has_uat=true
    [[ "$lower" == *"prod"* ]] && has_prod=true
  done <<< "$files"

  # Evidence key is produced whenever sequence validator runs.
  ENTERPRISE_UIPATH_PROMOTION_EVIDENCE="uipath_promotion_sequence_evidence"

  if [[ "$has_prod" == true && "$has_uat" == false ]]; then
    findings+=("UIPATH-PROMOTION-001|CRITICAL|promotion|0|Missing UAT evidence for PROD promotion|uipath-promotion|rulepacks/uipath#UIPATH-PROMOTION-001")
  fi

  if [[ "$has_prod" == true && "$has_dev" == true && "$has_uat" == false ]]; then
    findings+=("UIPATH-PROMOTION-002|CRITICAL|promotion|0|Direct DEV→PROD transition is blocked|uipath-promotion|rulepacks/uipath#UIPATH-PROMOTION-002")
  fi

  if [[ ${#findings[@]} -gt 0 ]]; then
    ENTERPRISE_UIPATH_PROMOTION_FINDINGS=$(printf '%s\n' "${findings[@]}")
  else
    ENTERPRISE_UIPATH_PROMOTION_FINDINGS=""
  fi
}
