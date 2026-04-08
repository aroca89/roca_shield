# Archivo de Reglas (AGENTS.md)

> Volver al [README](../README.md)

El archivo de reglas define los estándares de codificación que AHS aplica. Por defecto, AHS busca `AGENTS.md` en la raíz de tu proyecto.

---

## Propósito

El archivo de reglas se envía al proveedor de IA junto con tu código. La IA utiliza estas reglas para determinar si tu código pasa o falla la revisión.

**Mejores reglas = mejores revisiones.**

---

## Estructura Básica

```markdown
# Code Review Rules

## General
- Use meaningful variable names
- Keep functions under 50 lines
- Add comments for non-obvious logic

## UiPath
- Follow REFramework structure
- Use camelCase for variables with type prefix
- Use PascalCase for arguments with direction prefix
- Structured error handling with Try/Catch in every workflow

## Python
- Use type hints for function parameters and return values
- Follow PEP 8 naming conventions
- Use dataclasses or Pydantic for data models
```

---

## Consejos para Reglas Efectivas

### Sé Específico
```markdown
# MAL
- Write clean code

# BIEN
- Variables must use camelCase with Hungarian notation prefix (strName, intCount, dtStart)
- Arguments must use PascalCase with direction prefix (in_ConfigPath, out_Result, io_DataTable)
```

### Incluye Ejemplos
```markdown
## Naming Conventions

Good:
- `strTransactionId` (string variable)
- `in_OrchestratorUrl` (input argument)
- `CONFIG_ASSET_NAME` (constant/asset key)

Bad:
- `x` (meaningless)
- `data` (too generic)
- `transactionID` (wrong case for ID)
```

### Organiza por Tecnología
```markdown
## XAML Files
...

## Python Scripts
...

## JSON Configs
...
```

---

## Enfoque Basado en Skills

Para equipos más grandes, utiliza el enfoque basado en skills de [roca_skills](https://github.com/Aroca89/roca_skills):

```markdown
# AGENTS.md

## Skills Index
Load the relevant skill(s) before reviewing code.

| Skill | When to Apply |
|-------|--------------|
| uipath-naming-conventions | Any XAML file |
| uipath-process-structure | Process architecture |
| azdo-repo-structure | Repository organization |
```

---

## Archivo de Reglas Personalizado

Cambia el nombre del archivo de reglas en `.ahs`:

```bash
RULES_FILE="CODING_STANDARDS.md"
```

O usa cualquier archivo markdown:

```bash
RULES_FILE="docs/review-rules.md"
```
