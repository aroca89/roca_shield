# shellcheck shell=bash

Describe 'check_update()'
  # Importar las variables y función del script directamente
  setup() {
    VERSION="2.7.0"
    UPDATE_CHECK_REPO="Aroca89/roca_shield"
    YELLOW='\033[1;33m'
    NC='\033[0m'
  }

  BeforeEach 'setup'

  # Importar check_update del script principal
  Include "$PROJECT_ROOT/bin/ahs"

  Describe 'cuando hay una versión más nueva disponible'
    mock_curl() {
      echo '{"tag_name": "v2.8.0"}'
    }

    It 'muestra notificación de actualización para salto mayor'
      CURL_CMD="mock_curl"
      VERSION="1.0.0"
      When call check_update
      The status should be success
      The output should include "Update available"
      The output should include "v1.0.0"
      The output should include "v2.8.0"
      The output should include "brew update && brew upgrade ahs"
    End

    It 'muestra notificación de actualización para salto menor'
      CURL_CMD="mock_curl"
      VERSION="2.7.0"
      When call check_update
      The status should be success
      The output should include "Update available"
      The output should include "v2.8.0"
    End

    It 'muestra notificación de actualización para salto de parche'
      mock_curl_patch() {
        echo '{"tag_name": "v2.7.1"}'
      }
      CURL_CMD="mock_curl_patch"
      VERSION="2.7.0"
      When call check_update
      The status should be success
      The output should include "Update available"
      The output should include "v2.7.1"
    End
  End

  Describe 'cuando ya está actualizado'
    mock_curl_same() {
      echo '{"tag_name": "v2.7.0"}'
    }

    It 'no muestra nada cuando las versiones coinciden'
      CURL_CMD="mock_curl_same"
      VERSION="2.7.0"
      When call check_update
      The status should be success
      The output should equal ""
    End
  End

  Describe 'cuando se ejecuta una versión más nueva que la última publicada'
    mock_curl_older() {
      echo '{"tag_name": "v2.6.0"}'
    }

    It 'no muestra nada cuando la local es más nueva'
      CURL_CMD="mock_curl_older"
      VERSION="2.7.0"
      When call check_update
      The status should be success
      The output should equal ""
    End
  End

  Describe 'cuando la red falla'
    mock_curl_fail() {
      return 1
    }

    It 'tiene éxito silenciosamente ante fallo de curl'
      CURL_CMD="mock_curl_fail"
      When call check_update
      The status should be success
      The output should equal ""
    End
  End

  Describe 'cuando la respuesta es inválida'
    mock_curl_invalid() {
      echo 'not json at all'
    }

    It 'tiene éxito silenciosamente ante respuesta incorrecta'
      CURL_CMD="mock_curl_invalid"
      When call check_update
      The status should be success
      The output should equal ""
    End
  End

  Describe 'cuando tag_name está vacío'
    mock_curl_empty_tag() {
      echo '{"tag_name": ""}'
    }

    It 'tiene éxito silenciosamente ante tag vacío'
      CURL_CMD="mock_curl_empty_tag"
      When call check_update
      The status should be success
      The output should equal ""
    End
  End
End
