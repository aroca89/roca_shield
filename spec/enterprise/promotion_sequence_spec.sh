# shellcheck shell=bash

Describe 'UiPath promotion sequence'
  Include "$PROJECT_ROOT/lib/enterprise/gate.sh"

  setup() {
    TEMP_DIR=$(mktemp -d)
    cd "$TEMP_DIR" || exit 1
    git init --quiet
    mkdir -p workflows
    echo "dev artifact" > workflows/DEV_process.xaml
    echo "prod artifact" > workflows/PROD_process.xaml
    git add workflows/DEV_process.xaml workflows/PROD_process.xaml
    git commit -m "seed" --quiet
  }

  cleanup() {
    cd /
    rm -rf "$TEMP_DIR"
  }

  BeforeEach 'setup'
  AfterEach 'cleanup'

  It 'blocks PROD when UAT evidence is missing'
    files=$'workflows/DEV_process.xaml\nworkflows/PROD_process.xaml'

    When run enterprise_gate_run "$files" "ci" ".ahs/reports/promotion.json" ""
    The status should be failure
    The output of "grep -c 'UIPATH-PROMOTION-001' .ahs/reports/promotion.json" should eq 1
    The output of "grep -c '\"uipath_promotion_sequence_evidence\"' .ahs/reports/promotion.json" should eq 1
  End
End
