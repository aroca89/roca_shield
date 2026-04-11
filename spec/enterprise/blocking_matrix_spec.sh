# shellcheck shell=bash

Describe 'Enterprise blocking matrix'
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

  It 'blocks in ci mode when unbypassed CRITICAL exists'
    files="critical.py"
    report_path=".ahs/reports/test-blocking.json"

    When run enterprise_gate_run "$files" "ci" "$report_path" ""
    The status should be failure
    The output should include "precommit_latency_sample="

    The output of "grep -c '\"blocking_decision\": \"blocked\"' $report_path" should eq 1
    The output of "grep -c '\"blocking_matrix_results\"' $report_path" should eq 1
    The output of "grep -c '\"report_schema_valid\"' $report_path" should eq 1
  End
End
