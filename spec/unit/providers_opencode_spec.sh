# shellcheck shell=bash

Describe 'providers.sh soporte de opencode'
  Include "$LIB_DIR/providers.sh"

  Describe 'get_provider_info()'
    It 'devuelve información para opencode'
      When call get_provider_info "opencode"
      The output should include "OpenCode"
    End

    It 'devuelve información para opencode con modelo'
      When call get_provider_info "opencode:gpt-4"
      The output should include "OpenCode"
      The output should include "model: gpt-4"
    End
  End

  Describe 'execute_opencode()'
    # Mock del comando opencode - acepta prompt como argumento posicional
    opencode() {
      if [[ "$1" == "run" ]]; then
        shift # remove "run"
        if [[ "${1:-}" == "--model" ]]; then
           local model="$2"
           shift 2 # remove "--model" and model name
           echo "Run with model: $model"
           echo "$*" # echo the prompt (remaining args)
        else
           echo "Run default"
           echo "$*" # echo the prompt (remaining args)
        fi
      fi
    }

    It 'ejecuta opencode con el modelo por defecto'
      When call execute_opencode "" "test prompt"
      The output should include "Run default"
      The output should include "test prompt"
    End

    It 'ejecuta opencode con un modelo específico'
      When call execute_opencode "gpt-4" "test prompt"
      The output should include "Run with model: gpt-4"
      The output should include "test prompt"
    End
  End

  Describe 'validate_provider() - opencode'
    It 'tiene éxito cuando opencode CLI está disponible'
      # Mock de opencode para simular que existe
      opencode() { return 0; }

      When call validate_provider "opencode"
      The status should be success
    End

    It 'tiene éxito cuando opencode tiene un modelo especificado'
      # Mock de opencode para simular que existe
      opencode() { return 0; }

      When call validate_provider "opencode:gpt-4"
      The status should be success
    End

    It 'tiene éxito con formato de modelo anthropic'
      # Mock de opencode para simular que existe
      opencode() { return 0; }

      When call validate_provider "opencode:anthropic/claude-sonnet-4"
      The status should be success
    End
  End
End
