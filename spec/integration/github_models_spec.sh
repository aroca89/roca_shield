# shellcheck shell=bash

# ============================================================================
# Pruebas de integración de GitHub Models (SOLO LOCAL - NO SE EJECUTAN EN CI)
# ============================================================================
# Estas pruebas requieren:
#   - gh CLI instalado y autenticado
#   - GITHUB_TOKEN con acceso a GitHub Models
#
# Ejecutar localmente con:
#   shellspec spec/integration/github_models_spec.sh
# ============================================================================

Describe 'Integración con GitHub Models'
  Include lib/providers.sh

  # Verificar si GitHub Models está disponible
  github_models_available() {
    command -v gh &> /dev/null && gh auth status &> /dev/null 2>&1
  }

  skip_if_no_github_models() {
    ! github_models_available
  }

  Skip if "GitHub CLI not available or not authenticated" skip_if_no_github_models

  Describe 'execute_github_models()'
    It "se conecta a GitHub Models y obtiene una respuesta"
      When call execute_github_models "gpt-4o-mini" "Say hello in exactly 3 words"
      The status should be success
      The output should be present
    End
  End

  Describe 'Parseo de STATUS'
    It "devuelve una línea STATUS limpia que puede ser parseada"
      When call execute_github_models "gpt-4o-mini" "Respond with exactly: STATUS: PASSED"
      The status should be success
      The output should include "STATUS:"
    End
  End

  Describe 'Manejo de errores'
    It "falla correctamente con un modelo inválido"
      When call execute_github_models "nonexistent-model-12345" "test"
      The status should be failure
      The stderr should be present
    End
  End
End
