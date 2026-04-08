# shellcheck shell=bash

# ============================================================================
# Pruebas para execute_with_timeout() y execute_provider_with_timeout()
# ============================================================================
# TDD: Pruebas escritas ANTES de la implementación.
# Basado en el diseño del PR #20 de @ramarivera, con correcciones aplicadas.
# ============================================================================

Describe 'execute_with_timeout()'
  Include "$LIB_DIR/providers.sh"

  # Forzar modo no-TTY para pruebas consistentes
  setup() {
    export CI=true
    export AHS_NO_SPINNER=1
  }
  Before 'setup'

  cleanup() {
    unset CI
    unset AHS_NO_SPINNER
    unset AHS_TRACE
  }
  After 'cleanup'

  Describe 'ejecución exitosa de comando'
    It 'devuelve código de salida 0 para comando exitoso'
      When call execute_with_timeout 5 "TestProvider" echo "hello"
      The status should eq 0
      The output should include "hello"
      The stderr should include "Waiting for TestProvider"
    End

    It 'captura salida multilínea'
      When call execute_with_timeout 5 "TestProvider" bash -c 'echo "Line 1"; echo "Line 2"; echo "Line 3"'
      The status should eq 0
      The output should include "Line 1"
      The output should include "Line 2"
      The output should include "Line 3"
      The stderr should be present
    End
  End

  Describe 'ejecución fallida de comando'
    It 'devuelve código de salida distinto de cero para comando fallido'
      When call execute_with_timeout 5 "TestProvider" bash -c "exit 42"
      The status should eq 42
      The output should include "(provider returned no output)"
      The stderr should be present
    End

    It 'captura stderr del comando fallido'
      When call execute_with_timeout 5 "TestProvider" bash -c "echo 'error message' >&2; exit 1"
      The status should eq 1
      # stdout+stderr se combinan en el archivo de salida
      The output should include "error message"
      The stderr should be present
    End

    It 'devuelve código de salida 1 para comando false'
      When call execute_with_timeout 5 "TestProvider" false
      The status should eq 1
      The output should include "(provider returned no output)"
      The stderr should be present
    End
  End

  Describe 'comportamiento de timeout'
    It 'devuelve código de salida 124 cuando el comando excede el tiempo'
      When call execute_with_timeout 1 "TestProvider" sleep 10
      The status should eq 124
      The stderr should include "TIMEOUT"
    End

    It 'incluye la duración del timeout en el mensaje de error'
      When call execute_with_timeout 2 "SlowProvider" sleep 10
      The status should eq 124
      The stderr should include "2 seconds"
    End

    It 'sugiere aumentar TIMEOUT en el mensaje de error'
      When call execute_with_timeout 1 "TestProvider" sleep 10
      The status should eq 124
      The stderr should include "Increase TIMEOUT"
    End
  End

  Describe 'retroalimentación de progreso en modo no-TTY'
    It 'muestra mensaje de espera en stderr'
      When call execute_with_timeout 5 "TestProvider" echo "done"
      The status should eq 0
      The stderr should include "Waiting for TestProvider"
      The output should include "done"
    End

    It 'incluye el timeout en el mensaje de espera'
      When call execute_with_timeout 10 "TestProvider" echo "done"
      The status should eq 0
      The stderr should include "10s"
      The output should include "done"
    End
  End

  Describe 'modo traza'
    setup_trace() {
      export CI=true
      export AHS_NO_SPINNER=1
      export AHS_TRACE=1
    }
    Before 'setup_trace'

    It 'muestra salida de traza cuando AHS_TRACE está configurado'
      When call execute_with_timeout 5 "TestProvider" echo "test"
      The status should eq 0
      The stderr should include "[TRACE]"
      The output should include "test"
    End

    It 'muestra código de salida en la traza'
      When call execute_with_timeout 5 "TestProvider" bash -c "exit 7"
      The status should eq 7
      The stderr should include "exit_code=7"
      The output should include "(provider returned no output)"
    End
  End
End

Describe 'execute_provider_with_timeout()'
  Include "$LIB_DIR/providers.sh"

  setup() {
    export CI=true
    export AHS_NO_SPINNER=1
  }
  Before 'setup'

  cleanup() {
    unset CI
    unset AHS_NO_SPINNER
    unset OLLAMA_HOST
    unset LMSTUDIO_HOST
  }
  After 'cleanup'

  Describe 'fallback genérico para proveedores desconocidos'
    It 'usa execute_provider como fallback en lugar de fallar'
      # Mock de execute_provider para el proveedor desconocido
      execute_provider() {
        echo "FALLBACK_CALLED:$1"
      }

      When call execute_provider_with_timeout "some-new-provider" "test" 5
      The status should eq 0
      The output should include "FALLBACK_CALLED:some-new-provider"
      The stderr should be present
    End
  End

  Describe 'validación de host ollama'
    It 'falla con OLLAMA_HOST inválido antes de intentar la ejecución'
      OLLAMA_HOST="invalid://bad"

      When call execute_provider_with_timeout "ollama:llama3" "test" 5
      The status should be failure
      The stderr should include "Invalid OLLAMA_HOST"
    End
  End

  Describe 'validación de host lmstudio'
    It 'falla con LMSTUDIO_HOST inválido antes de intentar la ejecución'
      LMSTUDIO_HOST="invalid://bad"

      When call execute_provider_with_timeout "lmstudio" "test" 5
      The status should be failure
      The stderr should include "Invalid LMSTUDIO_HOST"
    End
  End

  Describe 'paso del parámetro timeout'
    It 'respeta el parámetro timeout agotando el tiempo de comandos lentos'
      When call execute_with_timeout 1 "TestProvider" sleep 10
      The status should eq 124
      The stderr should include "TIMEOUT"
    End
  End
End

Describe 'extracción del proveedor base en contexto de timeout'
  Include "$LIB_DIR/providers.sh"

  helper_get_base_provider() {
    local provider="$1"
    echo "${provider%%:*}"
  }

  It 'extrae el proveedor base de un proveedor simple'
    When call helper_get_base_provider "claude"
    The output should eq "claude"
  End

  It 'extrae el proveedor base de ollama:modelo'
    When call helper_get_base_provider "ollama:llama3.2"
    The output should eq "ollama"
  End

  It 'extrae el proveedor base de lmstudio:modelo'
    When call helper_get_base_provider "lmstudio:qwen"
    The output should eq "lmstudio"
  End
End
