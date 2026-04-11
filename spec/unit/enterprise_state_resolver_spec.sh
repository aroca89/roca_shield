# shellcheck shell=bash

Describe 'Enterprise state resolver'
  Include "$PROJECT_ROOT/lib/enterprise/gate.sh"

  resolve_state_snapshot() {
    local overlay_requested="$1"
    local overlay_available="$2"

    enterprise_state_resolve "$overlay_requested" "$overlay_available"
    printf '%s|%s\n' "$ENTERPRISE_STATE" "$ENTERPRISE_STATE_REMEDIATION"
  }

  state_is_canonical() {
    case "$1" in
      disabled|enabled|misconfigured)
        return 0
        ;;
      *)
        return 1
        ;;
    esac
  }

  canonical_state_for() {
    local overlay_requested="$1"
    local overlay_available="$2"

    enterprise_state_resolve "$overlay_requested" "$overlay_available"
    state_is_canonical "$ENTERPRISE_STATE"
  }

  It 'returns disabled when enterprise overlay is not requested'
    When call resolve_state_snapshot "false" "true"
    The status should be success
    The output should eq "disabled|"
  End

  It 'returns enabled when requested and enterprise payload is available'
    When call resolve_state_snapshot "true" "true"
    The status should be success
    The output should eq "enabled|"
  End

  It 'returns misconfigured and remediation when requested but payload is unavailable'
    When call resolve_state_snapshot "true" "false"
    The status should be success
    The output should include "misconfigured|"
    The output should include "lib/enterprise/**"
  End

  It 'emits exactly one canonical enterprise state'
    When call canonical_state_for "true" "false"
    The status should be success
  End
End
