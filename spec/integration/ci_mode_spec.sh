# shellcheck shell=bash

Describe 'Modo CI (--ci)'

  setup() {
    TEMP_DIR=$(mktemp -d)
    cd "$TEMP_DIR" || exit 1
    git init --quiet
    git config user.email "test@test.com"
    git config user.name "Test User"

    # Crear commit inicial
    echo "initial" > README.md
    git add README.md
    git commit -m "initial commit" --quiet

    # Crear configuración y reglas
    echo 'PROVIDER="claude"' > .ahs
    echo "# Rules" > AGENTS.md
    git add .ahs AGENTS.md
    git commit -m "add config" --quiet

    AHS_BIN="$PROJECT_ROOT/bin/ahs"
  }

  cleanup() {
    cd /
    rm -rf "$TEMP_DIR"
  }

  BeforeEach 'setup'
  AfterEach 'cleanup'

  Describe 'get_ci_files'
    It 'detecta archivos cambiados en el último commit'
      # Crear un nuevo commit con un archivo de prueba
      echo "test content" > test.ts
      git add test.ts
      git commit -m "add test file" --quiet

      # Ejecutar en modo CI - debería encontrar test.ts
      When call "$AHS_BIN" run --ci
      The output should include "test.ts"
      The output should include "CI (reviewing last commit)"
    End

    It 'filtra archivos por patrón'
      # Crear archivos con diferentes extensiones
      echo "ts content" > file.ts
      echo "js content" > file.js
      echo "md content" > file.md
      git add .
      git commit -m "add files" --quiet

      # Actualizar configuración para revisar solo archivos .ts
      echo 'PROVIDER="claude"' > .ahs
      echo 'FILE_PATTERNS="*.ts"' >> .ahs

      When call "$AHS_BIN" run --ci
      The output should include "file.ts"
      The output should not include "file.js"
      The output should not include "file.md"
    End

    It 'muestra advertencia cuando no hay archivos coincidentes en el último commit'
      # El último commit tiene AGENTS.md que no coincide con el patrón *.ts
      echo 'PROVIDER="claude"' > .ahs
      echo 'FILE_PATTERNS="*.ts"' >> .ahs

      When call "$AHS_BIN" run --ci
      The output should include "No matching files changed in last commit"
      The status should be success
    End

    It 'desactiva la caché en modo CI'
      echo "test" > test.ts
      git add test.ts
      git commit -m "add test" --quiet

      When call "$AHS_BIN" run --ci
      The output should include "disabled (CI mode)"
    End
  End

  Describe 'Manejo de AHS_CI_SOURCE_COMMIT'
    It 'incluye cambios anteriores cuando AHS_CI_SOURCE_COMMIT abarca dos commits'
      # Commit A (anterior): añadir old.ts
      echo "old" > old.ts
      git add old.ts
      git commit -m "add old file" --quiet

      # Commit B (reciente): añadir new.ts
      echo "new" > new.ts
      git add new.ts
      git commit -m "add new file" --quiet

      # Ejecutar con AHS_CI_SOURCE_COMMIT configurado para incluir dos commits atrás
      When call env AHS_CI_SOURCE_COMMIT=HEAD~2 "$AHS_BIN" run --ci
      The output should include "old.ts"
      The output should include "new.ts"
    End

    It 'solo revisa el último commit cuando AHS_CI_SOURCE_COMMIT no está definido'
      # Commit A (anterior): añadir older.ts
      echo "older" > older.ts
      git add older.ts
      git commit -m "add older file" --quiet

      # Commit B (reciente): añadir newer.ts
      echo "newer" > newer.ts
      git add newer.ts
      git commit -m "add newer file" --quiet

      # Ejecutar sin AHS_CI_SOURCE_COMMIT - solo debería incluir el commit más reciente
      When call "$AHS_BIN" run --ci
      The output should include "newer.ts"
      The output should not include "older.ts"
    End
  End

  Describe 'Excluye archivos eliminados'
    It 'no incluye archivos que fueron eliminados'
      # Crear y confirmar un archivo
      echo "content" > to_delete.ts
      git add to_delete.ts
      git commit -m "add file" --quiet

      # Eliminarlo en el siguiente commit
      rm to_delete.ts
      git add to_delete.ts
      git commit -m "delete file" --quiet

      # El modo CI no debería intentar revisar el archivo eliminado
      When call "$AHS_BIN" run --ci
      The output should not include "to_delete.ts"
    End
  End
End
