# shellcheck shell=bash

# ============================================================================
# Modo PR - Pruebas Unitarias
# ============================================================================
# Pruebas para la funcionalidad --pr-mode y --diff-only
# ============================================================================

Describe 'Modo PR'
  # Probamos las funciones de bin/ahs importándolas
  # Como bin/ahs tiene un main() que se ejecuta inmediatamente, necesitamos
  # extraer las funciones testeables a lib/ o probar indirectamente.
  # Por ahora, probamos las funciones auxiliares que estarán en lib/pr_mode.sh

  Include "$LIB_DIR/pr_mode.sh"

  Describe 'detect_base_branch()'
    It 'detecta main como rama base'
      git() {
        case "$1" in
          branch)
            echo "  feat/my-feature"
            echo "  main"
            echo "  develop"
            ;;
        esac
      }

      When call detect_base_branch
      The output should eq "main"
      The status should be success
    End

    It 'detecta master como rama base cuando main no está presente'
      git() {
        case "$1" in
          branch)
            echo "  feat/my-feature"
            echo "  master"
            ;;
        esac
      }

      When call detect_base_branch
      The output should eq "master"
      The status should be success
    End

    It 'detecta develop como rama base cuando main/master no están presentes'
      git() {
        case "$1" in
          branch)
            echo "  feat/my-feature"
            echo "  develop"
            ;;
        esac
      }

      When call detect_base_branch
      The output should eq "develop"
      The status should be success
    End

    It 'prefiere main sobre master cuando ambas existen'
      git() {
        case "$1" in
          branch)
            echo "  main"
            echo "  master"
            echo "  develop"
            ;;
        esac
      }

      When call detect_base_branch
      The output should eq "main"
      The status should be success
    End

    It 'falla cuando no se encuentra una rama base conocida'
      git() {
        case "$1" in
          branch)
            echo "  feat/my-feature"
            echo "  feat/other"
            ;;
        esac
      }

      When call detect_base_branch
      The status should be failure
      The stderr should include "Could not detect base branch"
    End

    It 'elimina espacios en blanco de los nombres de rama'
      git() {
        case "$1" in
          branch)
            echo "    main   "
            ;;
        esac
      }

      When call detect_base_branch
      The output should eq "main"
    End
  End

  Describe 'get_pr_range()'
    It 'devuelve formato base_branch...HEAD'
      detect_base_branch() { echo "main"; }

      When call get_pr_range ""
      The output should eq "main...HEAD"
      The status should be success
    End

    It 'usa PR_BASE_BRANCH cuando se proporciona'
      When call get_pr_range "release/v3"
      The output should eq "release/v3...HEAD"
      The status should be success
    End

    It 'usa la rama auto-detectada cuando PR_BASE_BRANCH está vacío'
      detect_base_branch() { echo "develop"; }

      When call get_pr_range ""
      The output should eq "develop...HEAD"
    End

    It 'falla cuando la detección falla y no se proporciona override'
      detect_base_branch() { echo "Could not detect base branch" >&2; return 1; }

      When call get_pr_range ""
      The status should be failure
      The stderr should include "Could not detect base branch"
    End
  End

  Describe 'get_pr_files()'
    It 'devuelve los archivos cambiados en el rango del PR'
      git() {
        case "$1" in
          diff)
            echo "src/app.ts"
            echo "src/utils.ts"
            echo "tests/app.test.ts"
            ;;
        esac
      }

      # Omitir verificación de existencia de archivos en pruebas unitarias
      AHS_SKIP_FILE_CHECK=true
      When call get_pr_files "main...HEAD" "*" ""
      The output should include "src/app.ts"
      The output should include "src/utils.ts"
      The output should include "tests/app.test.ts"
    End

    It 'filtra archivos por patrón'
      git() {
        case "$1" in
          diff)
            echo "src/app.ts"
            echo "src/utils.ts"
            echo "README.md"
            echo "package.json"
            ;;
        esac
      }

      AHS_SKIP_FILE_CHECK=true
      When call get_pr_files "main...HEAD" "*.ts" ""
      The output should include "src/app.ts"
      The output should include "src/utils.ts"
      The output should not include "README.md"
      The output should not include "package.json"
    End

    It 'excluye archivos que coinciden con patrones de exclusión'
      git() {
        case "$1" in
          diff)
            echo "src/app.ts"
            echo "src/app.test.ts"
            echo "src/utils.spec.ts"
            ;;
        esac
      }

      AHS_SKIP_FILE_CHECK=true
      When call get_pr_files "main...HEAD" "*.ts" "*.test.ts,*.spec.ts"
      The output should include "src/app.ts"
      The output should not include "src/app.test.ts"
      The output should not include "src/utils.spec.ts"
    End

    It 'devuelve vacío cuando ningún archivo coincide con los patrones'
      git() {
        case "$1" in
          diff)
            echo "README.md"
            echo "package.json"
            ;;
        esac
      }

      AHS_SKIP_FILE_CHECK=true
      When call get_pr_files "main...HEAD" "*.ts" ""
      The output should eq ""
    End

    It 'acepta patrón comodín para coincidir con todos los archivos'
      git() {
        case "$1" in
          diff)
            echo "src/app.ts"
            echo "README.md"
            echo "Makefile"
            ;;
        esac
      }

      AHS_SKIP_FILE_CHECK=true
      When call get_pr_files "main...HEAD" "*" ""
      The output should include "src/app.ts"
      The output should include "README.md"
      The output should include "Makefile"
    End
  End

  Describe 'get_pr_diff()'
    It 'devuelve la salida del diff para el rango del PR'
      git() {
        case "$1" in
          diff)
            echo "diff --git a/src/app.ts b/src/app.ts"
            echo "+++ b/src/app.ts"
            echo "@@ -1,3 +1,4 @@"
            echo "+const x = 1;"
            ;;
        esac
      }

      When call get_pr_diff "main...HEAD"
      The output should include "diff --git"
      The output should include "+const x = 1;"
    End

    It 'devuelve vacío cuando no existe diff'
      git() {
        case "$1" in
          diff) echo "" ;;
        esac
      }

      When call get_pr_diff "main...HEAD"
      The output should eq ""
    End
  End

  Describe 'validate_pr_mode_flags()'
    It 'tiene éxito con --pr-mode solo'
      When call validate_pr_mode_flags true false
      The status should be success
    End

    It 'tiene éxito con --pr-mode y --diff-only juntos'
      When call validate_pr_mode_flags true true
      The status should be success
    End

    It 'falla con --diff-only sin --pr-mode'
      When call validate_pr_mode_flags false true
      The status should be failure
      The stderr should include "diff-only"
      The stderr should include "pr-mode"
    End

    It 'tiene éxito cuando ninguna flag está activada'
      When call validate_pr_mode_flags false false
      The status should be success
    End
  End

  Describe 'build_pr_prompt()'
    It 'incluye las reglas en el prompt'
      When call build_pr_prompt "My coding rules" "src/app.ts" false "" "main"
      The output should include "My coding rules"
      The output should include "CODING STANDARDS"
    End

    It 'incluye la lista de archivos en el prompt'
      When call build_pr_prompt "rules" "src/app.ts
src/utils.ts" false "" "main"
      The output should include "src/app.ts"
      The output should include "src/utils.ts"
    End

    It 'incluye contexto del PR mencionando la rama base'
      When call build_pr_prompt "rules" "src/app.ts" false "" "main"
      The output should include "pull request"
      The output should include "main"
    End

    It 'incluye el diff cuando el modo diff_only está habilitado'
      diff_content="diff --git a/src/app.ts b/src/app.ts
+++ b/src/app.ts
@@ -1,3 +1,4 @@
+const x = 1;"

      When call build_pr_prompt "rules" "src/app.ts" true "$diff_content" "main"
      The output should include "DIFF"
      The output should include "+const x = 1;"
    End

    It 'solicita STATUS en la respuesta'
      When call build_pr_prompt "rules" "src/app.ts" false "" "main"
      The output should include "STATUS: PASSED"
      The output should include "STATUS: FAILED"
    End
  End
End
