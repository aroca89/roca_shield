# Configuración

> Volver al [README](../README.md)

AHS utiliza un archivo de configuración simple de clave-valor.

---

## Ubicaciones del Archivo de Configuración

AHS carga la configuración desde dos lugares, en orden:

1. **Configuración global** (valores por defecto a nivel de usuario)
   - Linux/macOS: `~/.config/ahs/config`
   - Windows: `%APPDATA%/ahs/config`

2. **Configuración del proyecto** (sobreescrituras por repositorio)
   - `.ahs` en la raíz del proyecto

La configuración del proyecto sobreescribe la configuración global. Las variables de entorno sobreescriben ambas.

---

## Crear una Configuración

```bash
ahs init
```

Esto crea un archivo `.ahs` con valores por defecto documentados.

---

## Opciones de Configuración

| Opción | Por defecto | Descripción |
|--------|-------------|-------------|
| `PROVIDER` | *(requerido)* | Proveedor de IA a utilizar |
| `FILE_PATTERNS` | `*` | Patrones de archivos a incluir, separados por comas |
| `EXCLUDE_PATTERNS` | *(vacío)* | Patrones de archivos a excluir, separados por comas |
| `RULES_FILE` | `AGENTS.md` | Archivo que contiene las reglas de revisión de código |
| `STRICT_MODE` | `true` | Fallar ante respuestas ambiguas de la IA |
| `TIMEOUT` | `300` | Segundos máximos de espera para la respuesta de la IA |
| `PR_BASE_BRANCH` | *(auto-detectar)* | Rama base para `--pr-mode` |

---

## Variables de Entorno

| Variable | Sobreescribe |
|----------|--------------|
| `AHS_PROVIDER` | `PROVIDER` |
| `AHS_TIMEOUT` | `TIMEOUT` |

---

## Ejemplos de Configuración

### Proyecto UiPath (XAML + JSON)

```bash
PROVIDER="claude"
FILE_PATTERNS="*.xaml,*.json,*.cs"
EXCLUDE_PATTERNS="*.nupkg,bin/*,obj/*"
RULES_FILE="AGENTS.md"
STRICT_MODE="true"
TIMEOUT="300"
```

### Proyecto Python

```bash
PROVIDER="claude"
FILE_PATTERNS="*.py"
EXCLUDE_PATTERNS="*_test.py,test_*.py,conftest.py"
RULES_FILE="AGENTS.md"
STRICT_MODE="true"
TIMEOUT="300"
```

### Proyecto Full Stack

```bash
PROVIDER="ollama:codellama"
FILE_PATTERNS="*.ts,*.tsx,*.py,*.xaml"
EXCLUDE_PATTERNS="*.test.ts,*.spec.ts,*_test.py,*.d.ts"
RULES_FILE="AGENTS.md"
STRICT_MODE="false"
TIMEOUT="600"
```
