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
  End
End
