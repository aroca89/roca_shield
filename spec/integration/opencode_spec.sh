# shellcheck shell=bash

# ============================================================================
# Pruebas de integración de OpenCode (SOLO LOCAL - NO SE EJECUTAN EN CI)
# ============================================================================
# Estas pruebas requieren OpenCode CLI instalado y configurado.
#
# Ejecutar localmente con:
#   shellspec spec/integration/opencode_spec.sh
# ============================================================================

Describe 'Integración con OpenCode'
  Include "$LIB_DIR/providers.sh"

  # Omitir pruebas si OpenCode no está disponible
  skip_if_no_opencode() {
    ! command -v opencode &> /dev/null
  }

  Skip if "OpenCode not available" skip_if_no_opencode

  Describe 'validate_provider()'
    It 'valida el proveedor opencode correctamente'
      When call validate_provider "opencode"
      The status should be success
    End

    It 'valida opencode con modelo correctamente'
      When call validate_provider "opencode:anthropic/claude-sonnet-4"
      The status should be success
    End
  End

  Describe 'execute_opencode()'
    It 'se conecta a OpenCode y obtiene una respuesta'
      When call execute_opencode "" "Say hello in exactly 3 words"
      The status should be success
      The output should be present
    End

    It 'funciona con un modelo específico'
      When call execute_opencode "anthropic/claude-sonnet-4" "Reply with: OK"
      The status should be success
      The output should be present
    End
  End

  Describe 'Parseo de STATUS'
    It 'devuelve una línea STATUS limpia que puede ser parseada'
      When call execute_opencode "" "Respond with exactly: STATUS: PASSED"
      The status should be success
      The output should include "STATUS:"
    End
  End
End
