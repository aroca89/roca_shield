# Comandos

> Volver al [README](../README.md)

Referencia completa de todos los comandos de AHS.

---

## `ahs init`

Crea un archivo de configuración `.ahs` de ejemplo en el directorio actual.

```bash
$ ahs init
✅ Created config file: .ahs
```

Si `.ahs` ya existe, solicita confirmación antes de sobreescribirlo.

---

## `ahs install`

Instala un hook de git en el repositorio actual.

```bash
# Instalar hook pre-commit (por defecto)
$ ahs install

# Instalar hook commit-msg
$ ahs install --commit-msg
```

**Comportamiento:**
- Crea el archivo de hook si no existe
- Si ya existe un hook, AHS inserta su bloque utilizando marcadores
- Si AHS ya está instalado, lo informa y sale
- Migra automáticamente hooks heredados de `gga`

---

## `ahs uninstall`

Elimina los hooks de AHS del repositorio actual.

```bash
$ ahs uninstall
```

**Comportamiento:**
- Elimina el bloque de AHS entre los marcadores
- Si el hook solo contenía AHS, elimina el archivo
- Verifica tanto los hooks pre-commit como commit-msg

---

## `ahs run`

Ejecuta la revisión de código en los archivos preparados (staged).

```bash
# Modo normal (con caché)
$ ahs run

# Ignorar caché
$ ahs run --no-cache

# Modo CI (revisar último commit)
$ ahs run --ci

# Modo PR (revisar todo el PR)
$ ahs run --pr-mode

# Modo PR solo con diferencias
$ ahs run --pr-mode --diff-only
```

### Opciones

| Flag | Descripción |
|------|-------------|
| `--no-cache` | Omitir caché, revisar todos los archivos coincidentes |
| `--ci` | Revisar archivos del último commit (HEAD~1..HEAD) |
| `--pr-mode` | Revisar todos los archivos modificados en el PR |
| `--diff-only` | Con `--pr-mode`: enviar diferencias en lugar de archivos completos |

### Códigos de Salida

| Código | Significado |
|--------|-------------|
| 0 | Revisión aprobada (o permitida en modo no estricto) |
| 1 | Revisión fallida o error |
| 130 | Cancelado por el usuario (Ctrl+C) |

---

## `ahs config`

Muestra la configuración actual.

```bash
$ ahs config
```

Muestra:
- Ubicaciones del archivo de configuración (global + proyecto)
- Todos los valores de configuración
- Estado del archivo de reglas

---

## `ahs cache`

Gestiona la caché de revisiones.

```bash
# Mostrar estado de la caché
$ ahs cache status

# Limpiar caché del proyecto
$ ahs cache clear

# Limpiar toda la caché
$ ahs cache clear-all
```

---

## `ahs version`

Muestra la versión instalada.

```bash
$ ahs version
ahs v1.0.0
```

También comprueba si hay actualizaciones en GitHub.

---

## `ahs help`

Muestra el mensaje de ayuda con todos los comandos y opciones.

```bash
$ ahs help
```
