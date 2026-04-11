# shellcheck shell=bash

Describe 'Enterprise bypass validity'
  Include "$PROJECT_ROOT/lib/enterprise/gate.sh"

  setup() {
    TEMP_DIR=$(mktemp -d)
    cd "$TEMP_DIR" || exit 1
    git init --quiet
    echo "AHS_CRITICAL" > critical.py
    git add critical.py
    git commit -m "seed" --quiet
  }

  cleanup() {
    cd /
    rm -rf "$TEMP_DIR"
  }

  BeforeEach 'setup'
  AfterEach 'cleanup'

  It 'does not suppress blocking with expired bypass'
    cat > bypass.env <<EOF
reason_code=hotfix
approver_id=sec-lead
ticket_id=SEC-1
expiry=2000-01-01
scope=*
EOF

    When run enterprise_gate_run "critical.py" "ci" ".ahs/reports/expired.json" "bypass.env"
    The status should be failure
    The output of "grep -c '\"blocking_decision\": \"blocked\"' .ahs/reports/expired.json" should eq 1
  End

  It 'produces bypass_audit_sample evidence key'
    cat > bypass.env <<EOF
reason_code=hotfix
approver_id=sec-lead
ticket_id=SEC-2
expiry=2099-01-01
scope=*
EOF

    When run enterprise_gate_run "critical.py" "ci" ".ahs/reports/valid.json" "bypass.env"
    The status should be success
    The output of "grep -c '\"bypass_audit_sample\"' .ahs/reports/valid.json" should eq 1
  End
End
