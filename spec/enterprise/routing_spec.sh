# shellcheck shell=bash

Describe 'Enterprise rules routing'
  Include "$PROJECT_ROOT/lib/enterprise/rules_engine.sh"

  It 'routes known extensions and falls back to generic for unknown'
    When call enterprise_rulepack_for_file "notes.custom"
    The status should be success
    The output should eq "generic"
  End

  It 'routes xaml/json/py/md correctly'
    The output of "enterprise_rulepack_for_file workflow.xaml" should eq "uipath"
    The output of "enterprise_rulepack_for_file config.json" should eq "json"
    The output of "enterprise_rulepack_for_file script.py" should eq "python"
    The output of "enterprise_rulepack_for_file docs.md" should eq "markdown"
  End
End
