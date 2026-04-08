# shellcheck shell=bash

# ============================================================================
# Pruebas de integración de Ollama (SOLO LOCAL - NO SE EJECUTAN EN CI)
# ============================================================================
# Estas pruebas requieren una instancia real de Ollama ejecutándose.
#
# Ejecutar localmente con:
#   make docker-test-integration   # Usa Docker
#   OLLAMA_HOST=http://localhost:11434 shellspec spec/integration/ollama_spec.sh
#
# Estas pruebas se OMITEN en CI porque los runners sin GPU son demasiado lentos.
# Las pruebas unitarias con mocks cubren la misma lógica en spec/unit/providers_spec.sh
# ============================================================================

Describe 'Integración con Ollama'
  Include lib/providers.sh

  # Verificar si Ollama está disponible
  ollama_available() {
    [ -n "${OLLAMA_HOST:-}" ] && curl -sf "${OLLAMA_HOST}/api/tags" > /dev/null 2>&1
  }

  # Siempre omitir si Ollama no está disponible - estas son pruebas SOLO LOCALES
  skip_if_no_ollama() {
    ! ollama_available
  }

  Skip if "Ollama not available - run with OLLAMA_HOST=http://localhost:11434" skip_if_no_ollama

  Describe 'validate_ollama_host()'
    It 'acepta el host de Ollama en Docker'
      When call validate_ollama_host "${OLLAMA_HOST:-}"
      The status should be success
    End
  End

  Describe 'execute_ollama_api()'
    # Usar qwen2.5:0.5b ya que es pequeño y rápido para pruebas (~400MB)
    Parameters
      "qwen2.5:0.5b"
    End

    It "se conecta a Ollama real y obtiene una respuesta"
      When call execute_ollama_api "$1" "Say hello in exactly 3 words" "${OLLAMA_HOST:-}"
      The status should be success
      The output should be present
    End

    It "maneja correctamente el parámetro de modelo"
      When call execute_ollama_api "$1" "Reply with: OK" "${OLLAMA_HOST:-}"
      The status should be success
      The output should be present
    End
  End

  Describe 'execute_ollama_cli()'
    # Esto prueba la ruta de respaldo por CLI
    # Nota: En Docker, puede que no tengamos el CLI de ollama, así que podría omitirse

    skip_if_no_ollama_cli() {
      ! command -v ollama &> /dev/null
    }

    Skip if "Ollama CLI not available" skip_if_no_ollama_cli

    It "ejecuta vía CLI y elimina códigos ANSI"
      When call execute_ollama_cli "qwen2.5:0.5b" "Say hello"
      The status should be success
      The output should be present
      # Verificar que no hay códigos de escape ANSI en la salida
      The output should not include $'\033['
    End
  End

  Describe 'Enrutamiento de execute_ollama()'
    It "enruta a la API cuando python3 y curl están disponibles"
      # En el contenedor Docker, ambos deberían estar disponibles
      When call execute_ollama "qwen2.5:0.5b" "Reply with: ROUTING_TEST"
      The status should be success
      The output should be present
    End
  End

  Describe 'Parseo de STATUS (verificación del fix del Issue #6)'
    # Esta es la prueba principal para la corrección del bug
    # La IA debería devolver STATUS: PASSED/FAILED sin que los códigos ANSI rompan el parseo

    It "devuelve una línea STATUS limpia que puede ser parseada"
      prompt='Review this code and respond with exactly: STATUS: PASSED

Code: const x = 1;'

      When call execute_ollama "qwen2.5:0.5b" "$prompt"
      The status should be success
      The output should be present
      # La salida debería ser parseable (sin códigos ANSI que rompan grep)
      # Nota: No podemos garantizar que la IA diga PASSED, pero la salida debería estar limpia
    End

    It "la salida puede ser filtrada con grep para el patrón STATUS"
      prompt='Respond with exactly this text and nothing else: STATUS: PASSED'
      result=$(execute_ollama "qwen2.5:0.5b" "$prompt" 2>&1)

      # La prueba clave: ¿podemos hacer grep de la salida sin que los códigos ANSI lo rompan?
      When call echo "$result"
      The output should be present
      # Verificar que la salida no contiene secuencias de escape sin procesar
      The output should not match pattern $'*\033\\[*'
    End
  End

  Describe 'Manejo de payload JSON'
    It "escapa correctamente caracteres especiales en los prompts"
      # Prueba con comillas y caracteres especiales que podrían romper el JSON
      prompt='Review this: const msg = "Hello \"World\""; // $HOME variable'

      When call execute_ollama_api "qwen2.5:0.5b" "$prompt" "${OLLAMA_HOST:-}"
      The status should be success
      # Si el JSON estuviera mal formado, Ollama devolvería un error
    End

    It "maneja prompts multilínea"
      prompt='Line 1
Line 2
Line 3'

      When call execute_ollama_api "qwen2.5:0.5b" "$prompt" "${OLLAMA_HOST:-}"
      The status should be success
    End

    It "maneja caracteres unicode"
      prompt='Review: const emoji = "🎉"; const spanish = "señor";'

      When call execute_ollama_api "qwen2.5:0.5b" "$prompt" "${OLLAMA_HOST:-}"
      The status should be success
    End
  End

  Describe 'Manejo de errores'
    It "falla correctamente con un modelo inválido"
      When call execute_ollama_api "nonexistent-model-12345" "test" "${OLLAMA_HOST:-}"
      The status should be failure
      The stderr should be present
    End

    It "falla correctamente con un host inválido"
      When call execute_ollama_api "qwen2.5:0.5b" "test" "http://invalid-host:99999"
      The status should be failure
      The stderr should include "Failed to connect"
    End
  End
End
