# shellcheck shell=bash

Describe 'Instalación/desinstalación de hooks Git'

  setup() {
    TEMP_DIR=$(mktemp -d)
    cd "$TEMP_DIR" || exit 1
    git init --quiet
    git config user.email "test@test.com"
    git config user.name "Test User"
    # Obtener la ruta a ahs desde el directorio de specs
    AHS_BIN="$PROJECT_ROOT/bin/ahs"
  }

  cleanup() {
    cd /
    rm -rf "$TEMP_DIR"
  }

  BeforeEach 'setup'
  AfterEach 'cleanup'

  Describe 'cmd_install'
    It 'crea el hook con marcadores en un repositorio nuevo'
      "$AHS_BIN" install >/dev/null 2>&1
      The path ".git/hooks/pre-commit" should be file
      The contents of file ".git/hooks/pre-commit" should include "# ======== AHS START ========"
      The contents of file ".git/hooks/pre-commit" should include "ahs run || exit 1"
      The contents of file ".git/hooks/pre-commit" should include "# ======== AHS END ========"
    End

    It 'añade al hook existente con marcadores'
      mkdir -p .git/hooks
      cat > .git/hooks/pre-commit << 'EOF'
#!/usr/bin/env bash
echo "existing hook"
EOF
      chmod +x .git/hooks/pre-commit

      "$AHS_BIN" install >/dev/null 2>&1

      The contents of file ".git/hooks/pre-commit" should include "existing hook"
      The contents of file ".git/hooks/pre-commit" should include "# ======== AHS START ========"
      The contents of file ".git/hooks/pre-commit" should include "ahs run || exit 1"
    End

    It 'no duplica si ya está instalado'
      "$AHS_BIN" install >/dev/null 2>&1
      "$AHS_BIN" install >/dev/null 2>&1

      # Contar ocurrencias de AHS START
      count=$(grep -c "AHS START" .git/hooks/pre-commit)
      The value "$count" should eq "1"
    End

    It 'usa git-path hooks para la ruta del hook (compatible con worktree)'
      # El hook debería instalarse en $(git rev-parse --git-path hooks)/
      # Esto resuelve correctamente a los hooks del repositorio principal incluso en worktrees
      "$AHS_BIN" install >/dev/null 2>&1

      hooks_dir=$(git rev-parse --git-path hooks)
      The path "$hooks_dir/pre-commit" should be file
    End

    It 'inserta antes de exit 0 en un hook existente'
      mkdir -p .git/hooks
      cat > .git/hooks/pre-commit << 'EOF'
#!/bin/sh
echo "other hook logic"
exit 0
EOF
      chmod +x .git/hooks/pre-commit

      "$AHS_BIN" install >/dev/null 2>&1

      # AHS debería aparecer ANTES del exit 0 final
      # Obtener números de línea
      ahs_line=$(grep -n "AHS START" .git/hooks/pre-commit | cut -d: -f1)
      exit_line=$(grep -n "^exit 0" .git/hooks/pre-commit | tail -1 | cut -d: -f1)

      # La línea de AHS debería ser menor que la línea de exit (aparece antes)
      The value "$ahs_line" should be present
      The value "$exit_line" should be present
      # Verificar que AHS aparece antes de exit - usando comando test con aserción
      Assert [ "$ahs_line" -lt "$exit_line" ]
    End

    It 'crea el hook commit-msg con la bandera --commit-msg'
      "$AHS_BIN" install --commit-msg >/dev/null 2>&1
      The path ".git/hooks/commit-msg" should be file
      The path ".git/hooks/pre-commit" should not be exist
      The contents of file ".git/hooks/commit-msg" should include "# ======== AHS START ========"
      The contents of file ".git/hooks/commit-msg" should include 'ahs run "$1" || exit 1'
      The contents of file ".git/hooks/commit-msg" should include "# ======== AHS END ========"
    End

    It 'el hook commit-msg pasa el archivo de mensaje del commit a ahs run'
      "$AHS_BIN" install --commit-msg >/dev/null 2>&1
      # El hook debería tener "$1" para pasar el archivo de mensaje del commit
      The contents of file ".git/hooks/commit-msg" should include '"$1"'
    End

    It 'el hook pre-commit NO tiene argumento $1'
      "$AHS_BIN" install >/dev/null 2>&1
      # El hook pre-commit debería usar "ahs run" simple sin $1
      The contents of file ".git/hooks/pre-commit" should include "ahs run || exit 1"
      The contents of file ".git/hooks/pre-commit" should not include '"$1"'
    End
  End

  Describe 'cmd_uninstall'
    It 'elimina completamente el archivo de hook solo con AHS'
      "$AHS_BIN" install >/dev/null 2>&1
      "$AHS_BIN" uninstall >/dev/null 2>&1

      The path ".git/hooks/pre-commit" should not be exist
    End

    It 'elimina solo la sección de AHS de un hook mixto'
      mkdir -p .git/hooks
      cat > .git/hooks/pre-commit << 'EOF'
#!/usr/bin/env bash
echo "existing hook"
EOF
      chmod +x .git/hooks/pre-commit

      "$AHS_BIN" install >/dev/null 2>&1
      "$AHS_BIN" uninstall >/dev/null 2>&1

      The path ".git/hooks/pre-commit" should be file
      The contents of file ".git/hooks/pre-commit" should include "existing hook"
      The contents of file ".git/hooks/pre-commit" should not include "AHS START"
      The contents of file ".git/hooks/pre-commit" should not include "ahs run"
    End

    It 'maneja hooks legacy sin marcadores'
      mkdir -p .git/hooks
      cat > .git/hooks/pre-commit << 'EOF'
#!/usr/bin/env bash
# AutomationHub Shield
ahs run || exit 1
EOF
      chmod +x .git/hooks/pre-commit

      "$AHS_BIN" uninstall >/dev/null 2>&1

      The path ".git/hooks/pre-commit" should not be exist
    End

    It 'elimina el hook commit-msg cuando se instaló con --commit-msg'
      "$AHS_BIN" install --commit-msg >/dev/null 2>&1
      "$AHS_BIN" uninstall >/dev/null 2>&1

      The path ".git/hooks/commit-msg" should not be exist
    End

    It 'elimina ambos hooks si ambos están instalados'
      # Instalar ambos hooks (caso borde - quizás el usuario ejecutó install dos veces con diferentes banderas)
      "$AHS_BIN" install >/dev/null 2>&1
      "$AHS_BIN" install --commit-msg >/dev/null 2>&1

      The path ".git/hooks/pre-commit" should be file
      The path ".git/hooks/commit-msg" should be file

      "$AHS_BIN" uninstall >/dev/null 2>&1

      The path ".git/hooks/pre-commit" should not be exist
      The path ".git/hooks/commit-msg" should not be exist
    End
  End
End
