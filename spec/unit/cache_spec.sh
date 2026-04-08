# shellcheck shell=bash

Describe 'cache.sh'
  Include "$LIB_DIR/cache.sh"

  Describe 'get_file_hash()'
    setup() {
      TEMP_DIR=$(mktemp -d)
      echo "test content" > "$TEMP_DIR/test.txt"
    }

    cleanup() {
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'devuelve un hash SHA256 de 64 caracteres'
      When call get_file_hash "$TEMP_DIR/test.txt"
      The status should be success
      The length of output should eq 64
    End

    It 'devuelve vacío para un archivo inexistente'
      When call get_file_hash "$TEMP_DIR/nonexistent.txt"
      The output should eq ""
    End

    It 'devuelve hashes diferentes para contenido diferente'
      echo "different content" > "$TEMP_DIR/other.txt"
      hash1=$(get_file_hash "$TEMP_DIR/test.txt")
      hash2=$(get_file_hash "$TEMP_DIR/other.txt")
      The value "$hash1" should not eq "$hash2"
    End

    It 'devuelve el mismo hash para el mismo contenido'
      echo "test content" > "$TEMP_DIR/copy.txt"
      hash1=$(get_file_hash "$TEMP_DIR/test.txt")
      hash2=$(get_file_hash "$TEMP_DIR/copy.txt")
      The value "$hash1" should eq "$hash2"
    End
  End

  Describe 'get_string_hash()'
    It 'devuelve un hash SHA256 de 64 caracteres'
      When call get_string_hash "test string"
      The status should be success
      The length of output should eq 64
    End

    It 'devuelve hashes diferentes para cadenas diferentes'
      hash1=$(get_string_hash "string1")
      hash2=$(get_string_hash "string2")
      The value "$hash1" should not eq "$hash2"
    End

    It 'devuelve el mismo hash para la misma cadena'
      hash1=$(get_string_hash "same")
      hash2=$(get_string_hash "same")
      The value "$hash1" should eq "$hash2"
    End
  End

  Describe 'get_project_id()'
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

    It 'devuelve un hash para un repositorio git'
      When call get_project_id
      The status should be success
      The length of output should eq 64
    End

    It 'devuelve un hash consistente para el mismo repositorio'
      hash1=$(get_project_id)
      hash2=$(get_project_id)
      The value "$hash1" should eq "$hash2"
    End
  End

  Describe 'get_metadata_hash()'
    setup() {
      TEMP_DIR=$(mktemp -d)
      echo "rules content" > "$TEMP_DIR/AGENTS.md"
      echo "config content" > "$TEMP_DIR/.ahs"
    }

    cleanup() {
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'devuelve un hash combinando reglas y configuración'
      When call get_metadata_hash "$TEMP_DIR/AGENTS.md" "$TEMP_DIR/.ahs"
      The status should be success
      The length of output should eq 64
    End

    It 'cambia cuando el archivo de reglas cambia'
      hash1=$(get_metadata_hash "$TEMP_DIR/AGENTS.md" "$TEMP_DIR/.ahs")
      echo "new rules" > "$TEMP_DIR/AGENTS.md"
      hash2=$(get_metadata_hash "$TEMP_DIR/AGENTS.md" "$TEMP_DIR/.ahs")
      The value "$hash1" should not eq "$hash2"
    End

    It 'cambia cuando el archivo de configuración cambia'
      hash1=$(get_metadata_hash "$TEMP_DIR/AGENTS.md" "$TEMP_DIR/.ahs")
      echo "new config" > "$TEMP_DIR/.ahs"
      hash2=$(get_metadata_hash "$TEMP_DIR/AGENTS.md" "$TEMP_DIR/.ahs")
      The value "$hash1" should not eq "$hash2"
    End
  End

  Describe 'init_cache()'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
      git init --quiet
      echo "rules" > AGENTS.md
      echo "config" > .ahs
      # Sobreescribir directorio de caché para pruebas
      export CACHE_DIR="$TEMP_DIR/.cache/ahs"
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'crea la estructura de directorios de caché'
      When call init_cache "AGENTS.md" ".ahs"
      The status should be success
      The output should be present
      The path "$CACHE_DIR" should be directory
    End

    It 'crea el archivo de metadatos'
      init_cache "AGENTS.md" ".ahs" > /dev/null
      cache_dir=$(get_project_cache_dir)
      The path "$cache_dir/metadata" should be file
    End

    It 'crea el subdirectorio de archivos'
      init_cache "AGENTS.md" ".ahs" > /dev/null
      cache_dir=$(get_project_cache_dir)
      The path "$cache_dir/files" should be directory
    End
  End

  Describe 'is_cache_valid()'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
      git init --quiet
      echo "rules" > AGENTS.md
      echo "config" > .ahs
      export CACHE_DIR="$TEMP_DIR/.cache/ahs"
      init_cache "AGENTS.md" ".ahs" > /dev/null
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'devuelve éxito cuando la caché es válida'
      When call is_cache_valid "AGENTS.md" ".ahs"
      The status should be success
    End

    It 'devuelve fallo cuando las reglas cambian'
      echo "new rules" > AGENTS.md
      When call is_cache_valid "AGENTS.md" ".ahs"
      The status should be failure
    End

    It 'devuelve fallo cuando la configuración cambia'
      echo "new config" > .ahs
      When call is_cache_valid "AGENTS.md" ".ahs"
      The status should be failure
    End
  End

  Describe 'cache_file_result() e is_file_cached()'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
      git init --quiet
      echo "rules" > AGENTS.md
      echo "config" > .ahs
      echo "file content" > test.ts
      export CACHE_DIR="$TEMP_DIR/.cache/ahs"
      init_cache "AGENTS.md" ".ahs" > /dev/null
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'almacena en caché un archivo con estado PASSED'
      When call cache_file_result "test.ts" "PASSED"
      The status should be success
    End

    It 'detecta un archivo en caché'
      cache_file_result "test.ts" "PASSED"
      When call is_file_cached "test.ts"
      The status should be success
    End

    It 'no detecta un archivo sin caché'
      When call is_file_cached "uncached.ts"
      The status should be failure
    End

    It 'invalida la caché cuando el contenido del archivo cambia'
      cache_file_result "test.ts" "PASSED"
      echo "new content" > test.ts
      When call is_file_cached "test.ts"
      The status should be failure
    End
  End

  Describe 'filter_uncached_files()'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
      git init --quiet
      echo "rules" > AGENTS.md
      echo "config" > .ahs
      echo "content1" > file1.ts
      echo "content2" > file2.ts
      echo "content3" > file3.ts
      export CACHE_DIR="$TEMP_DIR/.cache/ahs"
      init_cache "AGENTS.md" ".ahs" > /dev/null
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'devuelve todos los archivos cuando ninguno está en caché'
      files=$'file1.ts\nfile2.ts\nfile3.ts'
      When call filter_uncached_files "$files"
      The output should include "file1.ts"
      The output should include "file2.ts"
      The output should include "file3.ts"
    End

    It 'filtra los archivos en caché'
      cache_file_result "file1.ts" "PASSED"
      cache_file_result "file2.ts" "PASSED"
      files=$'file1.ts\nfile2.ts\nfile3.ts'
      When call filter_uncached_files "$files"
      The output should not include "file1.ts"
      The output should not include "file2.ts"
      The output should include "file3.ts"
    End

    It 'devuelve vacío cuando todos los archivos están en caché'
      cache_file_result "file1.ts" "PASSED"
      cache_file_result "file2.ts" "PASSED"
      cache_file_result "file3.ts" "PASSED"
      files=$'file1.ts\nfile2.ts\nfile3.ts'
      When call filter_uncached_files "$files"
      The output should eq ""
    End
  End

  Describe 'clear_project_cache()'
    setup() {
      TEMP_DIR=$(mktemp -d)
      cd "$TEMP_DIR"
      git init --quiet
      echo "rules" > AGENTS.md
      echo "config" > .ahs
      export CACHE_DIR="$TEMP_DIR/.cache/ahs"
      init_cache "AGENTS.md" ".ahs" > /dev/null
    }

    cleanup() {
      cd /
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'elimina el directorio de caché del proyecto'
      cache_dir=$(get_project_cache_dir)
      clear_project_cache
      The path "$cache_dir" should not be exist
    End
  End

  Describe 'clear_all_cache()'
    setup() {
      TEMP_DIR=$(mktemp -d)
      export CACHE_DIR="$TEMP_DIR/.cache/ahs"
      mkdir -p "$CACHE_DIR/project1"
      mkdir -p "$CACHE_DIR/project2"
    }

    cleanup() {
      rm -rf "$TEMP_DIR"
    }

    BeforeEach 'setup'
    AfterEach 'cleanup'

    It 'elimina el directorio de caché completo'
      clear_all_cache
      The path "$CACHE_DIR" should not be exist
    End
  End
End
