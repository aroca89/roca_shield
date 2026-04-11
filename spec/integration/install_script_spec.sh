# shellcheck shell=bash

Describe 'install.sh'
  setup() {
    TEMP_DIR=$(mktemp -d)
    FAKE_INSTALL_DIR="$TEMP_DIR/bin"
    mkdir -p "$FAKE_INSTALL_DIR"
  }

  cleanup() {
    cd /
    rm -rf "$TEMP_DIR"
  }

  BeforeEach 'setup'
  AfterEach 'cleanup'

  Describe 'Copia todos los archivos lib requeridos'
    It 'copia providers.sh al directorio lib'
      HOME="$TEMP_DIR" INSTALL_DIR="$FAKE_INSTALL_DIR" \
        bash -c 'echo "y" | bash "$1/install.sh"' _ "$PROJECT_ROOT" 2>/dev/null
      The path "$TEMP_DIR/.local/share/ahs/lib/providers.sh" should be file
    End

    It 'copia cache.sh al directorio lib'
      HOME="$TEMP_DIR" INSTALL_DIR="$FAKE_INSTALL_DIR" \
        bash -c 'echo "y" | bash "$1/install.sh"' _ "$PROJECT_ROOT" 2>/dev/null
      The path "$TEMP_DIR/.local/share/ahs/lib/cache.sh" should be file
    End

    It 'copia pr_mode.sh al directorio lib'
      HOME="$TEMP_DIR" INSTALL_DIR="$FAKE_INSTALL_DIR" \
        bash -c 'echo "y" | bash "$1/install.sh"' _ "$PROJECT_ROOT" 2>/dev/null
      The path "$TEMP_DIR/.local/share/ahs/lib/pr_mode.sh" should be file
    End

    It 'copia lib/enterprise/gate.sh al directorio lib'
      HOME="$TEMP_DIR" INSTALL_DIR="$FAKE_INSTALL_DIR" \
        bash -c 'echo "y" | bash "$1/install.sh"' _ "$PROJECT_ROOT" 2>/dev/null
      The path "$TEMP_DIR/.local/share/ahs/lib/enterprise/gate.sh" should be file
    End

    It 'falla con EH-PKG-001 cuando enterprise es estricto y payload incompleto'
      cp -R "$PROJECT_ROOT" "$TEMP_DIR/project-copy"
      rm -f "$TEMP_DIR/project-copy/lib/enterprise/gate.sh"

      When run HOME="$TEMP_DIR" AHS_ENTERPRISE_REQUIRED=true bash -c 'echo "y" | bash "$1/project-copy/install.sh"' _ "$TEMP_DIR"
      The status should be failure
      The output should include "EH-PKG-001"
    End
  End
End
