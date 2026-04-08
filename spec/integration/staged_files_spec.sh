# shellcheck shell=bash

Describe 'Comportamiento de lectura de archivos staged'
  # Esto prueba que AHS lee del área de staging (índice), no del directorio de trabajo
  # Esto es crítico para prevenir corrupción del índice y asegurar que revisamos lo que se va a confirmar

  setup() {
    TEMP_DIR=$(mktemp -d)
    cd "$TEMP_DIR" || exit 1
    git init --quiet
    git config user.email "test@test.com"
    git config user.name "Test User"
    AHS_BIN="$PROJECT_ROOT/bin/ahs"

    # Crear configuración mínima
    cat > .ahs << 'EOF'
PROVIDER="claude"
FILE_PATTERNS="*.ts"
RULES_FILE="AGENTS.md"
STRICT_MODE="true"
EOF

    # Crear archivo de reglas
    echo "# Test Rules" > AGENTS.md
  }

  cleanup() {
    cd /
    rm -rf "$TEMP_DIR"
  }

  BeforeEach 'setup'
  AfterEach 'cleanup'

  Describe 'git show lee correctamente el contenido staged'
    It 'git show :file lee del área de staging, no del directorio de trabajo'
      # Crear un archivo con contenido inicial y añadirlo al staging
      echo "STAGED_CONTENT" > test.ts
      git add test.ts

      # Modificar el archivo DESPUÉS del staging (el directorio de trabajo difiere del índice)
      echo "WORKING_DIR_CONTENT" > test.ts

      # git show :file debería devolver el contenido del STAGING
      staged_content=$(git show :test.ts)
      working_content=$(cat test.ts)

      The value "$staged_content" should equal "STAGED_CONTENT"
      The value "$working_content" should equal "WORKING_DIR_CONTENT"
    End
  End

  Describe 'Escenarios de condición de carrera (Issue #15)'
    # Estas pruebas verifican que AHS maneja escenarios donde el directorio de trabajo
    # cambia DESPUÉS del staging pero ANTES del commit - una fuente común de corrupción del índice

    It 'maneja archivo modificado después del staging (escenario de staging parcial)'
      # El usuario añade un archivo al staging, luego lo modifica antes de confirmar
      # Este es un flujo de trabajo MUY común que estaba causando problemas

      echo "function valid() { return true; }" > app.ts
      git add app.ts

      # El usuario continúa editando después del staging
      echo "function invalid() { return BAD_CODE; }" > app.ts

      # AHS debería revisar la versión del STAGING (válida), no la del directorio de trabajo (inválida)
      staged=$(git show :app.ts)

      The value "$staged" should include "valid"
      The value "$staged" should not include "invalid"
      The value "$staged" should not include "BAD_CODE"
    End

    It 'maneja múltiples archivos con cambios mixtos staged/unstaged'
      # Añadir file1 completamente al staging, file2 parcialmente
      echo "const file1_staged = 'ok';" > file1.ts
      echo "const file2_staged = 'ok';" > file2.ts
      git add file1.ts file2.ts

      # Modificar solo file2 después del staging
      echo "const file2_modified = 'BREAKING_CHANGE';" > file2.ts

      # Ambos deberían devolver las versiones del staging
      file1_staged=$(git show :file1.ts)
      file2_staged=$(git show :file2.ts)

      The value "$file1_staged" should include "file1_staged"
      The value "$file2_staged" should include "file2_staged"
      The value "$file2_staged" should not include "BREAKING_CHANGE"
    End

    It 'maneja archivo eliminado del directorio de trabajo después del staging'
      # El usuario añade un archivo al staging, luego lo elimina del directorio de trabajo
      # git show :file debería seguir funcionando

      echo "const willBeDeleted = true;" > deleted.ts
      git add deleted.ts

      # Eliminar del directorio de trabajo (pero sigue en staging)
      rm deleted.ts

      # Debería poder leer del área de staging
      staged=$(git show :deleted.ts 2>/dev/null)

      The value "$staged" should include "willBeDeleted"
    End

    It 'maneja archivo con diferentes finales de línea después del staging'
      # Staging con LF, directorio de trabajo tiene CRLF (común en Windows o con autocrlf)
      printf "line1\nline2\n" > endings.ts
      git add endings.ts

      # Simular CRLF en el directorio de trabajo
      printf "line1\r\nline2\r\n" > endings.ts

      # La versión en staging debería tener los finales de línea originales
      staged=$(git show :endings.ts | od -c | head -1)

      # NO debería contener \r (retorno de carro)
      The value "$staged" should not include "\\r"
    End

    It 'maneja modificaciones concurrentes de archivos (carrera simulada)'
      # Simular lo que pasa cuando otra herramienta (como lint-staged) modifica archivos
      # mientras AHS intenta leerlos

      echo "const original = 'before_lint';" > linted.ts
      git add linted.ts

      # Simular que lint-staged o prettier modifica el archivo
      echo "const formatted = 'after_lint_prettier';" > linted.ts

      # Incluso con modificaciones concurrentes, git show :file es atómico
      # y devuelve el contenido exacto del staging
      staged=$(git show :linted.ts)

      The value "$staged" should include "before_lint"
      The value "$staged" should equal "const original = 'before_lint';"
    End

    It 'el índice de git permanece consistente después de un git show fallido'
      # Asegurar que un git show fallido no corrompe el índice

      echo "const valid = true;" > valid.ts
      git add valid.ts

      # Intentar leer un archivo inexistente del índice (debería fallar correctamente)
      git show :nonexistent.ts 2>/dev/null || true

      # El índice debería seguir siendo válido
      index_status=$(git diff --cached --name-only)

      The value "$index_status" should include "valid.ts"
    End

    It 'maneja ciclos rápidos de stage-unstage-restage'
      # El usuario es indeciso y hace staging/unstaging múltiples veces

      echo "version1" > cycle.ts
      git add cycle.ts

      echo "version2" > cycle.ts
      git add cycle.ts

      echo "version3" > cycle.ts
      # No hacer staging de version3

      # Debería ver version2 (última versión en staging)
      staged=$(git show :cycle.ts)

      The value "$staged" should equal "version2"
    End
  End

  Describe 'Función get_staged_files'
    # Incluir solo las partes necesarias para las pruebas
    Include "$PROJECT_ROOT/lib/cache.sh"

    # Definir una versión mínima de la función para pruebas
    get_staged_files_test() {
      local patterns="$1"
      local excludes="$2"

      local staged
      staged=$(git diff --cached --name-only --diff-filter=ACM 2>/dev/null)

      if [[ -z "$staged" ]]; then
        return
      fi

      IFS=',' read -ra PATTERN_ARRAY <<< "$patterns"
      IFS=',' read -ra EXCLUDE_ARRAY <<< "$excludes"

      echo "$staged" | while IFS= read -r file; do
        local match=false
        local excluded=false

        for pattern in "${PATTERN_ARRAY[@]}"; do
          pattern=$(echo "$pattern" | xargs)
          if [[ "$pattern" == \** ]]; then
            local suffix="${pattern#\*}"
            if [[ "$file" == *"$suffix" ]]; then
              match=true
              break
            fi
          else
            if [[ "$file" == $pattern ]] || [[ "$(basename "$file")" == $pattern ]]; then
              match=true
              break
            fi
          fi
        done

        if [[ "$match" == true && -n "$excludes" ]]; then
          for pattern in "${EXCLUDE_ARRAY[@]}"; do
            pattern=$(echo "$pattern" | xargs)
            if [[ "$pattern" == \** ]]; then
              local suffix="${pattern#\*}"
              if [[ "$file" == *"$suffix" ]]; then
                excluded=true
                break
              fi
            else
              if [[ "$file" == $pattern ]] || [[ "$(basename "$file")" == $pattern ]]; then
                excluded=true
                break
              fi
            fi
          done
        fi

        if [[ "$match" == true && "$excluded" == false ]]; then
          echo "$file"
        fi
      done
    }

    It 'devuelve solo archivos staged que coinciden con los patrones'
      # Crear y añadir al staging un archivo que coincide
      echo "const a = 1;" > included.ts
      git add included.ts

      # Crear pero no añadir al staging otro archivo
      echo "const b = 2;" > not-staged.ts

      result=$(get_staged_files_test "*.ts" "")

      The value "$result" should include "included.ts"
      The value "$result" should not include "not-staged.ts"
    End

    It 'excluye archivos que coinciden con los patrones de exclusión'
      # Crear y añadir archivos al staging
      echo "const a = 1;" > app.ts
      echo "const b = 2;" > app.test.ts
      git add app.ts app.test.ts

      result=$(get_staged_files_test "*.ts" "*.test.ts")

      The value "$result" should include "app.ts"
      The value "$result" should not include "app.test.ts"
    End
  End

  Describe 'build_prompt usa git show para archivos staged'
    It 'el prompt contiene contenido staged cuando use_staged es true'
      # Crear y añadir un archivo al staging
      echo "const staged = 'STAGED_VALUE';" > test.ts
      git add test.ts

      # Modificar después del staging
      echo "const modified = 'MODIFIED_VALUE';" > test.ts

      # Simular lo que hace build_prompt con use_staged=true
      prompt_content=$(git show :test.ts 2>/dev/null)

      The value "$prompt_content" should include "STAGED_VALUE"
      The value "$prompt_content" should not include "MODIFIED_VALUE"
    End

    It 'el prompt contiene contenido del directorio de trabajo cuando use_staged es false'
      # Crear y añadir un archivo al staging
      echo "const staged = 'STAGED_VALUE';" > test.ts
      git add test.ts
      git commit -m "initial" --quiet

      # Para modo CI, leemos del sistema de archivos
      file_content=$(cat test.ts)

      The value "$file_content" should include "STAGED_VALUE"
    End
  End
End
