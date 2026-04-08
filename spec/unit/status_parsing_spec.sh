# shellcheck shell=bash

Describe 'Parseo de STATUS (Issue #18)'
  # Probar la lógica de parseo de status directamente
  # El parseo debe encontrar STATUS: PASSED/FAILED en las primeras 15 líneas
  # y aceptar formato markdown como **STATUS: PASSED**

  parse_status() {
    local response="$1"
    local status_check
    status_check=$(echo "$response" | head -n 15)

    if echo "$status_check" | grep -q "STATUS: PASSED"; then
      echo "PASSED"
      return 0
    elif echo "$status_check" | grep -q "STATUS: FAILED"; then
      echo "FAILED"
      return 0
    else
      echo "AMBIGUOUS"
      return 1
    fi
  }

  Describe 'STATUS en la primera línea'
    It 'detecta PASSED en la primera línea'
      When call parse_status "STATUS: PASSED
All files comply with standards."
      The output should equal "PASSED"
      The status should be success
    End

    It 'detecta FAILED en la primera línea'
      When call parse_status "STATUS: FAILED
- file.ts: missing type annotation"
      The output should equal "FAILED"
      The status should be success
    End
  End

  Describe 'STATUS con texto preámbulo (escenario Issue #18)'
    It 'detecta PASSED después del reconocimiento de instrucciones'
      When call parse_status "# 📋 Instructions loaded!
- /path/to/AGENTS.md
- /path/to/config/AGENTS.md
---
STATUS: PASSED
All files comply with standards."
      The output should equal "PASSED"
      The status should be success
    End

    It 'detecta FAILED después del reconocimiento de instrucciones'
      When call parse_status "# 📋 Instructions loaded!
- /path/to/AGENTS.md
---
STATUS: FAILED
- file.ts: violation found"
      The output should equal "FAILED"
      The status should be success
    End
  End

  Describe 'STATUS con formato markdown'
    It 'detecta **STATUS: PASSED** (markdown negrita)'
      When call parse_status "# Review
**STATUS: PASSED**
All good!"
      The output should equal "PASSED"
      The status should be success
    End

    It 'detecta **STATUS: FAILED** (markdown negrita)'
      When call parse_status "# Review
**STATUS: FAILED**
Issues found."
      The output should equal "FAILED"
      The status should be success
    End

    It 'detecta *STATUS: PASSED* (markdown cursiva)'
      When call parse_status "*STATUS: PASSED*
Review complete."
      The output should equal "PASSED"
      The status should be success
    End

    It 'detecta STATUS: PASSED con markdown final'
      When call parse_status "STATUS: PASSED ✅
All checks passed."
      The output should equal "PASSED"
      The status should be success
    End
  End

  Describe 'STATUS más allá de las primeras 15 líneas'
    It 'devuelve AMBIGUOUS cuando STATUS está en la línea 16'
      # 15 líneas de preámbulo + STATUS en la línea 16 (no debería encontrarse)
      response="Line 1
Line 2
Line 3
Line 4
Line 5
Line 6
Line 7
Line 8
Line 9
Line 10
Line 11
Line 12
Line 13
Line 14
Line 15
STATUS: PASSED"

      When call parse_status "$response"
      The output should equal "AMBIGUOUS"
      The status should be failure
    End

    It 'detecta STATUS en la línea 15 (límite)'
      # 14 líneas de preámbulo + STATUS en la línea 15 (debería encontrarse)
      response="Line 1
Line 2
Line 3
Line 4
Line 5
Line 6
Line 7
Line 8
Line 9
Line 10
Line 11
Line 12
Line 13
Line 14
STATUS: PASSED"

      When call parse_status "$response"
      The output should equal "PASSED"
      The status should be success
    End
  End

  Describe 'casos límite'
    It 'devuelve AMBIGUOUS cuando no se encuentra STATUS'
      When call parse_status "This is a review without status.
The code looks good.
No issues found."
      The output should equal "AMBIGUOUS"
      The status should be failure
    End

    It 'devuelve AMBIGUOUS para respuesta vacía'
      When call parse_status ""
      The output should equal "AMBIGUOUS"
      The status should be failure
    End

    It 'maneja STATUS en medio de la línea'
      When call parse_status "Review result: STATUS: PASSED - all good"
      The output should equal "PASSED"
      The status should be success
    End

    It 'prioriza el primer STATUS encontrado (PASSED antes que FAILED)'
      When call parse_status "STATUS: PASSED
Note: Almost STATUS: FAILED on one check"
      The output should equal "PASSED"
      The status should be success
    End
  End
End
