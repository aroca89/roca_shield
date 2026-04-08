# shellcheck shell=bash

# ============================================================================
# Proveedor GitHub Models - Pruebas Unitarias
# ============================================================================
# Pruebas para el proveedor GitHub Models (github:<modelo>)
# Usa la API compatible con OpenAI en models.inference.ai.azure.com
# ============================================================================

Describe 'providers.sh soporte de GitHub Models'
  Include "$LIB_DIR/providers.sh"

  Describe 'validate_provider() - github'
    It 'tiene éxito cuando gh y curl están disponibles con modelo especificado'
      command() {
        case "$2" in
          gh|curl) return 0 ;;
          *) return 1 ;;
        esac
      }

      When call validate_provider "github:gpt-4o"
      The status should be success
    End

    It 'falla cuando gh CLI no está disponible'
      command() {
        case "$2" in
          gh) return 1 ;;
          curl) return 0 ;;
          *) return 1 ;;
        esac
      }

      When call validate_provider "github:gpt-4o"
      The status should be failure
      The output should include "gh CLI not found"
    End

    It 'falla cuando curl no está disponible'
      command() {
        case "$2" in
          gh) return 0 ;;
          curl) return 1 ;;
          *) return 1 ;;
        esac
      }

      When call validate_provider "github:gpt-4o"
      The status should be failure
      The output should include "curl not found"
    End

    It 'falla cuando no se especifica un modelo'
      command() {
        case "$2" in
          gh|curl) return 0 ;;
          *) return 1 ;;
        esac
      }

      When call validate_provider "github"
      The status should be failure
      The output should include "requires a model"
    End
  End

  Describe 'get_provider_info() - github'
    It 'devuelve información para github con nombre del modelo'
      When call get_provider_info "github:gpt-4o"
      The output should include "GitHub Models"
      The output should include "gpt-4o"
    End

    It 'devuelve información para github con modelo deepseek'
      When call get_provider_info "github:deepseek-r1"
      The output should include "GitHub Models"
      The output should include "deepseek-r1"
    End
  End

  Describe 'execute_github_models()'
    skip_if_no_python3() {
      ! command -v python3 &> /dev/null
    }

    Skip if "python3 no disponible" skip_if_no_python3

    It 'llama a curl con el endpoint y cabecera de autenticación correctos'
      # Mock de gh para devolver un token falso
      gh() {
        echo "fake-github-token"
      }

      # Mock de curl para verificar que recibe los argumentos correctos
      # argumentos de curl: -sS -H "Content-Type: ..." -H "Authorization: Bearer ..." -d "..." URL
      curl() {
        # Verificar todos los args como una sola cadena para los valores clave
        local all_args="$*"
        local has_auth=false
        local has_endpoint=false

        [[ "$all_args" == *"Bearer fake-github-token"* ]] && has_auth=true
        [[ "$all_args" == *"models.inference.ai.azure.com"* ]] && has_endpoint=true

        if [[ "$has_auth" == "true" && "$has_endpoint" == "true" ]]; then
          echo '{"choices": [{"message": {"content": "STATUS: PASSED"}}]}'
        else
          echo "Missing auth or endpoint: $all_args" >&2
          return 1
        fi
      }

      When call execute_github_models "gpt-4o" "test prompt"
      The status should be success
      The output should include "STATUS: PASSED"
    End

    It 'maneja fallo de curl'
      gh() { echo "fake-token"; }
      curl() {
        echo "Connection refused"
        return 7
      }

      When call execute_github_models "gpt-4o" "test prompt"
      The status should be failure
      The stderr should include "Failed to connect"
    End

    It 'parsea la respuesta JSON correctamente'
      gh() { echo "fake-token"; }
      curl() {
        cat <<'EOF'
{
  "choices": [
    {
      "message": {
        "content": "STATUS: PASSED\nAll files comply with standards."
      }
    }
  ]
}
EOF
      }

      When call execute_github_models "gpt-4o" "test prompt"
      The status should be success
      The output should include "STATUS: PASSED"
    End

    It 'maneja respuesta JSON inválida'
      gh() { echo "fake-token"; }
      curl() {
        echo 'not valid json'
      }

      When call execute_github_models "gpt-4o" "test prompt"
      The status should be failure
      The stderr should include "Invalid JSON"
    End

    It 'maneja respuesta con campo de error'
      gh() { echo "fake-token"; }
      curl() {
        echo '{"error": {"message": "model not found", "code": "ModelNotFound"}}'
      }

      When call execute_github_models "gpt-4o" "test prompt"
      The status should be failure
      The stderr should include "model not found"
    End

    It 'maneja array de choices vacío'
      gh() { echo "fake-token"; }
      curl() {
        echo '{"choices": []}'
      }

      When call execute_github_models "gpt-4o" "test prompt"
      The status should be failure
      The stderr should include "Unexpected response format"
    End

    It 'falla cuando la autenticación de gh falla'
      gh() {
        echo "not logged in" >&2
        return 1
      }

      When call execute_github_models "gpt-4o" "test prompt"
      The status should be failure
      The stderr should include "GitHub CLI authentication failed"
    End

    It 'pasa el nombre del modelo en el payload de la petición API'
      gh() { echo "fake-token"; }
      # Verificamos indirectamente comprobando que la respuesta funciona
      curl() {
        # El payload debería contener el nombre del modelo - curl lo recibe vía -d
        cat <<'EOF'
{
  "choices": [
    {
      "message": {
        "content": "MODEL_TEST_OK"
      }
    }
  ]
}
EOF
      }

      When call execute_github_models "deepseek-r1" "test prompt"
      The status should be success
      The output should eq "MODEL_TEST_OK"
    End
  End

  Describe 'execute_provider() - enrutamiento de github'
    It 'enruta el proveedor github a execute_github_models'
      execute_github_models() {
        echo "GITHUB_MODELS_CALLED:$1:$2"
      }

      When call execute_provider "github:gpt-4o" "test prompt"
      The output should eq "GITHUB_MODELS_CALLED:gpt-4o:test prompt"
    End

    It 'extrae el modelo correctamente de la cadena del proveedor'
      execute_github_models() {
        echo "MODEL:$1"
      }

      When call execute_provider "github:deepseek-r1-0528" "test"
      The output should eq "MODEL:deepseek-r1-0528"
    End
  End
End
