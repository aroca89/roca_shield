# Ejemplos

> Volver al [README](../README.md)

Ejemplos de uso real de AHS.

---

## Proyecto UiPath RPA

### Configuración (`.ahs`)

```bash
PROVIDER="claude"
FILE_PATTERNS="*.xaml,*.json,*.cs"
EXCLUDE_PATTERNS="*.nupkg,bin/*,obj/*,.local/*"
RULES_FILE="AGENTS.md"
STRICT_MODE="true"
TIMEOUT="300"
```

### Archivo de Reglas (`AGENTS.md`)

```markdown
# UiPath Code Review Rules

## Process Structure
- All attended/unattended processes must use REFramework
- Dispatcher and Performer must be separate projects
- Main.xaml must only contain the state machine or flowchart

## Naming Conventions
- Variables: camelCase with type prefix (strName, intCount, dtStart)
- Arguments: PascalCase with direction prefix (in_Config, out_Result, io_DataTable)
- Assets: SCREAMING_SNAKE_CASE (CONFIG_SMTP_SERVER)

## Error Handling
- Every workflow must have Try/Catch at the top level
- Log exceptions with BusinessRuleException or SystemException
- Never use generic Exception catch without re-throwing

## Selectors
- Use dynamic selectors with wildcards for volatile attributes
- Never hardcode window titles
- Use aaname or automationid over idx
```

---

## Proyecto de Automatización con Python

### Configuración (`.ahs`)

```bash
PROVIDER="claude"
FILE_PATTERNS="*.py"
EXCLUDE_PATTERNS="*_test.py,test_*.py,conftest.py,__pycache__/*"
RULES_FILE="AGENTS.md"
STRICT_MODE="true"
TIMEOUT="300"
```

---

## Flujo de Trabajo: Desarrollo Diario

```bash
# Mañana: comenzar a trabajar
cd ~/projects/my-rpa-project

# Hacer cambios en los archivos
# ...

# Preparar cambios (stage)
git add process/Main.xaml process/GetTransactionData.xaml

# Hacer commit — AHS revisa automáticamente
git commit -m "feat: add retry logic for transaction processing"
# AHS se ejecuta, revisa Main.xaml y GetTransactionData.xaml
# Si la revisión pasa: el commit se completa
# Si la revisión falla: el commit se bloquea, corrige los problemas primero
```

---

## Flujo de Trabajo: Revisión de PR

```bash
# Crear rama de funcionalidad
git checkout -b feat/queue-based-dispatcher

# Hacer cambios en múltiples commits
# ...

# Antes de crear el PR, revisar todos los cambios
ahs run --pr-mode

# O revisar solo las diferencias (más rápido, más económico)
ahs run --pr-mode --diff-only
```

---

## Flujo de Trabajo: CI/CD

```yaml
# En tu pipeline
- name: Code Review
  run: ahs run --ci
  env:
    AHS_PROVIDER: claude
```

El flag `--ci` revisa solo los archivos modificados en el último commit, perfecto para integración en pipelines.
