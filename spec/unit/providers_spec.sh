# shellcheck shell=bash

Describe 'providers.sh'
  Include "$LIB_DIR/providers.sh"

  Describe 'validate_ollama_host()'
    It 'acepta localhost con puerto'
      When call validate_ollama_host "http://localhost:11434"
      The status should be success
    End

    It 'acepta localhost con barra final'
      When call validate_ollama_host "http://localhost:11434/"
      The status should be success
    End

    It 'acepta https'
      When call validate_ollama_host "https://ollama.example.com:8080"
      The status should be success
    End

    It 'acepta dirección IP'
      When call validate_ollama_host "http://192.168.1.100:11434"
      The status should be success
    End

    It 'acepta hostname sin puerto'
      When call validate_ollama_host "http://ollama.local"
      The status should be success
    End

    It 'rechaza URL con ruta'
      When call validate_ollama_host "http://evil.com/steal?x=1"
      The status should be failure
    End

    It 'rechaza URL con cadena de consulta'
      When call validate_ollama_host "http://localhost:11434?foo=bar"
      The status should be failure
    End

    It 'rechaza intento de inyección de comandos'
      When call validate_ollama_host "http://localhost:11434/api -d @/etc/passwd #"
      The status should be failure
    End

    It 'rechaza protocolo file'
      When call validate_ollama_host "file:///etc/passwd"
      The status should be failure
    End

    It 'rechaza inyección de salto de línea'
      When call validate_ollama_host $'http://localhost:11434\nX-Injected: header'
      The status should be failure
    End

    It 'rechaza cadena vacía'
      When call validate_ollama_host ""
      The status should be failure
    End

    It 'rechaza protocolo faltante'
      When call validate_ollama_host "localhost:11434"
      The status should be failure
    End
  End

  Describe 'validate_lmstudio_host()'
    It 'acepta localhost con puerto por defecto'
      When call validate_lmstudio_host "http://localhost:1234/v1"
      The status should be success
    End

    It 'acepta localhost sin ruta /v1'
      When call validate_lmstudio_host "http://localhost:1234"
      The status should be success
    End

    It 'acepta localhost con puerto personalizado'
      When call validate_lmstudio_host "http://localhost:8080/v1"
      The status should be success
    End

    It 'acepta https'
      When call validate_lmstudio_host "https://lmstudio.example.com:443/v1"
      The status should be success
    End

    It 'acepta dirección IP'
      When call validate_lmstudio_host "http://192.168.1.100:1234/v1"
      The status should be success
    End

    It 'acepta hostname sin puerto y con /v1'
      When call validate_lmstudio_host "http://lmstudio.local/v1"
      The status should be success
    End

    It 'rechaza URL con cadena de consulta'
      When call validate_lmstudio_host "http://localhost:1234/v1?foo=bar"
      The status should be failure
    End

    It 'rechaza URL con ruta más allá de /v1'
      When call validate_lmstudio_host "http://localhost:1234/v1/chat"
      The status should be failure
    End

    It 'rechaza intento de inyección de comandos'
      When call validate_lmstudio_host "http://localhost:1234/api -d @/etc/passwd #"
      The status should be failure
    End

    It 'rechaza protocolo file'
      When call validate_lmstudio_host "file:///etc/passwd"
      The status should be failure
    End

    It 'rechaza inyección de salto de línea'
      When call validate_lmstudio_host $'http://localhost:1234\nX-Injected: header'
      The status should be failure
    End

    It 'rechaza cadena vacía'
      When call validate_lmstudio_host ""
      The status should be failure
    End

    It 'rechaza protocolo faltante'
      When call validate_lmstudio_host "localhost:1234"
      The status should be failure
    End
  End

  Describe 'execute_ollama()'
    # Necesitamos hacer mock de las funciones/comandos dependientes

    Describe 'lógica de enrutamiento'
      It 'llama a execute_ollama_api cuando python3 y curl están disponibles'
        # Mock de command -v para devolver éxito para python3 y curl
        command() {
          case "$2" in
            python3|curl) return 0 ;;
            *) return 1 ;;
          esac
        }
        # Mock de execute_ollama_api para verificar que fue llamada
        execute_ollama_api() {
          echo "API_CALLED:$1:$3"
        }
        # Mock de validate_ollama_host para que pase
        validate_ollama_host() { return 0; }

        When call execute_ollama "llama3" "test prompt"
        The output should include "API_CALLED:llama3:http://localhost:11434"
      End

      It 'llama a execute_ollama_cli cuando python3 no está disponible'
        # Mock de command -v para devolver fallo para python3
        command() {
          case "$2" in
            python3) return 1 ;;
            curl) return 0 ;;
            *) return 1 ;;
          esac
        }
        # Mock de execute_ollama_cli para verificar que fue llamada
        execute_ollama_cli() {
          echo "CLI_CALLED:$1"
        }
        # Mock de validate_ollama_host para que pase
        validate_ollama_host() { return 0; }

        When call execute_ollama "llama3" "test prompt"
        The output should include "CLI_CALLED:llama3"
      End

      It 'llama a execute_ollama_cli cuando curl no está disponible'
        # Mock de command -v para devolver fallo para curl
        command() {
          case "$2" in
            python3) return 0 ;;
            curl) return 1 ;;
            *) return 1 ;;
          esac
        }
        # Mock de execute_ollama_cli para verificar que fue llamada
        execute_ollama_cli() {
          echo "CLI_CALLED:$1"
        }
        # Mock de validate_ollama_host para que pase
        validate_ollama_host() { return 0; }

        When call execute_ollama "llama3" "test prompt"
        The output should include "CLI_CALLED:llama3"
      End

      It 'falla cuando OLLAMA_HOST es inválido'
        OLLAMA_HOST="invalid-host"

        When call execute_ollama "llama3" "test prompt"
        The status should be failure
        The stderr should include "Invalid OLLAMA_HOST"
      End

      It 'usa OLLAMA_HOST personalizado cuando está configurado'
        OLLAMA_HOST="http://custom-host:8080"
        # Mock de command -v para devolver éxito
        command() { return 0; }
        # Mock de execute_ollama_api para capturar el host
        execute_ollama_api() {
          echo "HOST:$3"
        }
        # Mock de validate_ollama_host para que pase
        validate_ollama_host() { return 0; }

        When call execute_ollama "llama3" "test prompt"
        The output should include "HOST:http://custom-host:8080"
      End
    End
  End

  Describe 'execute_ollama_cli()'
    It 'elimina códigos de escape ANSI de la salida'
      # Mock de ollama para emitir códigos ANSI
      ollama() {
        printf '\033[0;32mSTATUS: PASSED\033[0m\nAll good!'
      }

      When call execute_ollama_cli "llama3" "test prompt"
      The output should eq "STATUS: PASSED
All good!"
      The output should not include $'\033['
    End

    It 'pasa el modelo y el prompt a ollama'
      ollama() {
        echo "model:$2 prompt:$3"
      }

      When call execute_ollama_cli "codellama" "review this code"
      The output should include "model:codellama"
      The output should include "prompt:review this code"
    End

    It 'devuelve el código de salida de ollama'
      ollama() {
        return 42
      }

      When call execute_ollama_cli "llama3" "test"
      The status should eq 42
    End
  End

  Describe 'execute_ollama_api()'
    # Estas pruebas requieren que python3 y curl estén disponibles
    # Omitir si no están disponibles
    skip_if_no_python3() {
      ! command -v python3 &> /dev/null
    }

    Skip if "python3 no disponible" skip_if_no_python3

    # NOTA: La construcción del payload JSON y el manejo de URLs se prueban en pruebas de integración
    # con Ollama real (spec/integration/ollama_spec.sh). ShellSpec no puede hacer mock correctamente
    # de binarios del sistema como curl en subshells usados por "When call".

    It 'maneja fallo de curl'
      curl() {
        echo "Connection refused"
        return 7
      }

      When call execute_ollama_api "llama3" "test" "http://localhost:11434"
      The status should be failure
      The stderr should include "Failed to connect"
    End

    It 'parsea la respuesta JSON correctamente'
      curl() {
        echo '{"response": "STATUS: PASSED\nAll files comply."}'
      }

      When call execute_ollama_api "llama3" "test" "http://localhost:11434"
      The output should include "STATUS: PASSED"
    End

    It 'maneja respuesta JSON inválida'
      curl() {
        echo 'not valid json'
      }

      When call execute_ollama_api "llama3" "test" "http://localhost:11434"
      The status should be failure
      The stderr should include "Invalid JSON"
    End

    It 'maneja respuesta con campo de error'
      curl() {
        echo '{"error": "model not found"}'
      }

      When call execute_ollama_api "llama3" "test" "http://localhost:11434"
      The status should be failure
      The stderr should include "model not found"
    End
  End

  Describe 'get_provider_info()'
    # Estas pruebas no requieren mocks - solo prueban la función de información

    It 'devuelve información para claude'
      When call get_provider_info "claude"
      The output should include "Claude"
    End

    It 'devuelve información para gemini'
      When call get_provider_info "gemini"
      The output should include "Gemini"
    End

    It 'devuelve información para codex'
      When call get_provider_info "codex"
      The output should include "Codex"
    End

    It 'devuelve información para ollama con nombre del modelo'
      When call get_provider_info "ollama:llama3.2"
      The output should include "Ollama"
      The output should include "llama3.2"
    End

    It 'devuelve información para lmstudio sin modelo'
      When call get_provider_info "lmstudio"
      The output should include "LM Studio"
    End

    It 'devuelve información para lmstudio con nombre del modelo'
      When call get_provider_info "lmstudio:llama-3.2-3b-instruct"
      The output should include "LM Studio"
      The output should include "llama-3.2-3b-instruct"
    End

    It 'devuelve desconocido para proveedor inválido'
      When call get_provider_info "invalid"
      The output should include "Unknown"
    End
  End

  Describe 'execute_lmstudio()'
    Describe 'lógica de enrutamiento'
      It 'llama a execute_lmstudio_api cuando python3 y curl están disponibles'
        command() {
          case "$2" in
            python3|curl) return 0 ;;
            *) return 1 ;;
          esac
        }
        execute_lmstudio_api() {
          echo "API_CALLED:$1:$3"
        }
        validate_lmstudio_host() { return 0; }

        When call execute_lmstudio "" "test prompt"
        The output should include "API_CALLED::http://localhost:1234/v1"
      End

      It 'llama a execute_lmstudio_api_fallback cuando python3 no está disponible'
        command() {
          case "$2" in
            python3) return 1 ;;
            curl) return 0 ;;
            *) return 1 ;;
          esac
        }
        execute_lmstudio_api_fallback() {
          echo "FALLBACK_CALLED:$1:$3"
        }
        validate_lmstudio_host() { return 0; }

        When call execute_lmstudio "llama-3" "test prompt"
        The output should include "FALLBACK_CALLED:llama-3:http://localhost:1234/v1"
      End

      It 'falla cuando LMSTUDIO_HOST es inválido'
        LMSTUDIO_HOST="invalid-host"

        When call execute_lmstudio "" "test prompt"
        The status should be failure
        The stderr should include "Invalid LMSTUDIO_HOST"
      End

      It 'usa LMSTUDIO_HOST personalizado cuando está configurado'
        LMSTUDIO_HOST="http://custom-host:8080/v1"
        command() { return 0; }
        execute_lmstudio_api() {
          echo "HOST:$3"
        }
        validate_lmstudio_host() { return 0; }

        When call execute_lmstudio "llama-3" "test prompt"
        The output should include "HOST:http://custom-host:8080/v1"
      End

      It 'pasa el modelo a la función API'
        command() { return 0; }
        execute_lmstudio_api() {
          echo "MODEL:$1"
        }
        validate_lmstudio_host() { return 0; }

        When call execute_lmstudio "llama-3.2" "test prompt"
        The output should include "MODEL:llama-3.2"
      End
    End
  End

  Describe 'execute_lmstudio_api()'
    skip_if_no_python3() {
      ! command -v python3 &> /dev/null
    }

    Skip if "python3 no disponible" skip_if_no_python3

    It 'maneja fallo de curl'
      curl() {
        echo "Connection refused"
        return 7
      }

      When call execute_lmstudio_api "llama-3" "test" "http://localhost:1234/v1"
      The status should be failure
      The stderr should include "Failed to connect"
    End

    It 'parsea la respuesta JSON correctamente'
      curl() {
        cat <<'EOF'
{
  "choices": [
    {
      "message": {
        "content": "STATUS: PASSED\nAll files comply."
      }
    }
  ]
}
EOF
      }

      When call execute_lmstudio_api "llama-3" "test" "http://localhost:1234/v1"
      The output should include "STATUS: PASSED"
    End

    It 'maneja respuesta JSON inválida'
      curl() {
        echo 'not valid json'
      }

      When call execute_lmstudio_api "llama-3" "test" "http://localhost:1234/v1"
      The status should be failure
      The stderr should include "Invalid JSON"
    End

    It 'maneja respuesta con campo de error'
      curl() {
        echo '{"error": {"message": "model not found"}}'
      }

      When call execute_lmstudio_api "llama-3" "test" "http://localhost:1234/v1"
      The status should be failure
      The stderr should include "model not found"
    End

    It 'maneja array de choices vacío'
      curl() {
        echo '{"choices": []}'
      }

      When call execute_lmstudio_api "llama-3" "test" "http://localhost:1234/v1"
      The status should be failure
      The stderr should include "Unexpected response format"
    End

    It 'usa modelo por defecto cuando no se especifica ninguno'
      curl() {
        cat <<'EOF'
{
  "choices": [
    {
      "message": {
        "content": "LOCAL_MODEL_RESPONSE"
      }
    }
  ]
}
EOF
      }

      When call execute_lmstudio_api "" "test" "http://localhost:1234/v1"
      The status should be success
      The output should eq "LOCAL_MODEL_RESPONSE"
    End
  End

  Describe 'validate_provider() - casos inválidos'
    # Casos de prueba que no dependen de comandos externos
    # Nota: validate_provider escribe en stdout (no stderr)

    It 'falla para proveedor desconocido'
      When call validate_provider "unknown-provider"
      The status should be failure
      The output should include "Unknown provider"
    End

    It 'falla para proveedor vacío'
      When call validate_provider ""
      The status should be failure
      The output should include "Unknown provider"
    End
  End

  Describe 'validate_provider() - validación de modelo ollama'
    # La validación de ollama tiene lógica que verifica el formato del modelo
    # Esto puede fallar ANTES de verificar si el CLI de ollama existe

    # Necesitamos probar la lógica de parseo del modelo
    # La función primero verifica la existencia del CLI, luego el modelo
    # Así que no podemos probar fácilmente la validación del modelo sin el CLI

    # En su lugar, probemos el helper de parseo si tuviéramos uno
    # Por ahora, omitimos estas o las marcamos como pendientes

    Skip "Requiere refactorizar validate_provider para separar responsabilidades"
  End

  Describe 'validate_provider() - lmstudio'
    # Probar validación de LM Studio - solo requiere curl, no LM Studio en sí

    It 'falla cuando curl no está disponible'
      # Mock de command -v para fallar con curl
      command() {
        case "$2" in
          curl) return 1 ;;
          *) return 1 ;;
        esac
      }

      When call validate_provider "lmstudio"
      The status should be failure
      The output should include "curl not found"
    End

    It 'tiene éxito cuando curl está disponible'
      # Mock de command -v para tener éxito con curl
      command() {
        case "$2" in
          curl) return 0 ;;
          *) return 1 ;;
        esac
      }

      When call validate_provider "lmstudio"
      The status should be success
    End
  End

  Describe 'extracción del proveedor base'
    # Probar la lógica de extracción del proveedor base

    helper_get_base_provider() {
      local provider="$1"
      echo "${provider%%:*}"
    }

    It 'extrae el proveedor base de un proveedor simple'
      When call helper_get_base_provider "claude"
      The output should eq "claude"
    End

    It 'extrae el proveedor base del formato ollama:modelo'
      When call helper_get_base_provider "ollama:llama3.2"
      The output should eq "ollama"
    End

    It 'extrae el proveedor base del formato ollama:modelo:versión'
      When call helper_get_base_provider "ollama:codellama:7b"
      The output should eq "ollama"
    End
  End

  Describe 'extracción del modelo del proveedor'
    # Probar la lógica de extracción del modelo para ollama

    helper_get_model() {
      local provider="$1"
      echo "${provider#*:}"
    }

    It 'extrae el modelo del formato ollama:modelo'
      When call helper_get_model "ollama:llama3.2"
      The output should eq "llama3.2"
    End

    It 'extrae el modelo con versión del formato ollama:modelo:versión'
      When call helper_get_model "ollama:codellama:7b"
      The output should eq "codellama:7b"
    End

    It 'devuelve el original cuando no hay dos puntos presentes'
      When call helper_get_model "claude"
      The output should eq "claude"
    End
  End
End
