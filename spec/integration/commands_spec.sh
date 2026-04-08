# shellcheck shell=bash

Describe 'Comandos de ahs'
  # Ruta al script ahs
  ahs() {
    "$PROJECT_ROOT/bin/ahs" "$@"
  }

  Describe 'ahs version'
    It 'devuelve el número de versión'
      When call ahs version
      The status should be success
      The output should include "ahs v"
    End

    It 'acepta la bandera --version'
      When call ahs --version
      The status should be success
      The output should include "ahs v"
    End

    It 'acepta la bandera -v'
      When call ahs -v
      The status should be success
      The output should include "ahs v"
    End
  End

  Describe 'ahs help'
    It 'muestra el mensaje de ayuda'
      When call ahs help
      The status should be success
      The output should include "USAGE"
      The output should include "COMMANDS"
    End

    It 'acepta la bandera --help'
      When call ahs --help
      The status should be success
      The output should include "USAGE"
    End

    It 'muestra la ayuda cuando no se proporciona un comando'
      When call ahs
      The status should be success
      The output should include "USAGE"
    End

    It 'lista todos los comandos'
      When call ahs help
      The output should include "run"
      The output should include "install"
      The output should include "uninstall"
      The output should include "config"
      The output should include "init"
      The output should include "cache"
    End

    It 'muestra la opción --ci en la ayuda'
      When call ahs help
      The output should include "--ci"
      The output should include "CI mode"
    End
  End

  Describe 'ahs init'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'crea el archivo de configuración .ahs'
      When call ahs init
      The status should be success
      The output should be present
      The path ".ahs" should be file
    End

    It 'el archivo de configuración contiene PROVIDER'
      ahs init > /dev/null
      The contents of file ".ahs" should include "PROVIDER"
    End

    It 'el archivo de configuración contiene FILE_PATTERNS'
      ahs init > /dev/null
      The contents of file ".ahs" should include "FILE_PATTERNS"
    End

    It 'el archivo de configuración contiene EXCLUDE_PATTERNS'
      ahs init > /dev/null
      The contents of file ".ahs" should include "EXCLUDE_PATTERNS"
    End

    It 'el archivo de configuración contiene RULES_FILE'
      ahs init > /dev/null
      The contents of file ".ahs" should include "RULES_FILE"
    End

    It 'el archivo de configuración contiene STRICT_MODE'
      ahs init > /dev/null
      The contents of file ".ahs" should include "STRICT_MODE"
    End
  End

  Describe 'ahs config'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'muestra la configuración'
      When call ahs config
      The status should be success
      The output should include "Configuration"
    End

    It 'muestra proveedor no configurado cuando no hay config'
      When call ahs config
      The output should include "Not configured"
    End

    It 'muestra el proveedor cuando está configurado'
      echo 'PROVIDER="claude"' > .ahs
      When call ahs config
      The output should include "claude"
    End

    It 'muestra el estado del archivo de reglas'
      When call ahs config
      The output should include "Rules File"
    End
  End

  Describe 'ahs install'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
      git init --quiet
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'crea el hook pre-commit'
      When call ahs install
      The status should be success
      The output should be present
      The path ".git/hooks/pre-commit" should be file
    End

    It 'el hook contiene el comando ahs run'
      ahs install > /dev/null
      The contents of file ".git/hooks/pre-commit" should include "ahs run"
    End

    It 'el hook es ejecutable'
      ahs install > /dev/null
      The path ".git/hooks/pre-commit" should be executable
    End

    It 'falla si no está en un repositorio git'
      rm -rf .git
      When call ahs install
      The status should be failure
      The output should include "Not a git repository"
    End
  End

  Describe 'ahs uninstall'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
      git init --quiet
      ahs install > /dev/null
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'elimina el hook pre-commit'
      When call ahs uninstall
      The status should be success
      The output should be present
      The path ".git/hooks/pre-commit" should not be exist
    End

    It 'tiene éxito si el hook no existe'
      rm .git/hooks/pre-commit
      When call ahs uninstall
      The status should be success
      The output should be present
    End
  End

  Describe 'ahs cache'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
      git init --quiet
      echo "rules" > AGENTS.md
      echo 'PROVIDER="claude"' > .ahs
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    Describe 'ahs cache status'
      It 'muestra el estado de la caché'
        When call ahs cache status
        The status should be success
        The output should include "Cache Status"
      End
    End

    Describe 'ahs cache clear'
      It 'limpia la caché del proyecto'
        When call ahs cache clear
        The status should be success
        The output should include "Cleared cache"
      End
    End

    Describe 'ahs cache clear-all'
      It 'limpia toda la caché'
        When call ahs cache clear-all
        The status should be success
        The output should include "Cleared all cache"
      End
    End

    Describe 'Subcomando inválido'
      It 'falla para un subcomando de caché desconocido'
        When call ahs cache invalid
        The status should be failure
        The output should include "Unknown cache command"
      End
    End
  End

  Describe 'Comando desconocido'
    It 'falla con un mensaje de error'
      When call ahs unknown-command
      The status should be failure
      The output should include "Unknown command"
    End
  End
End
