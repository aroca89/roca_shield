# Contribuir a AutomationHub Shield (AHS)

Este proyecto sigue un **flujo de trabajo estricto basado en issues**. No se acepta ningún PR sin un issue vinculado y aprobado. Lee este documento antes de abrir cualquier issue o PR.

---

## Flujo de Trabajo de Contribución

```
Open Issue → Get status:approved → Open PR → Add type:* label → Review & Merge
```

Toda contribución sigue exactamente estos pasos — sin excepciones.

---

## Paso 1: Abrir un Issue

Usa la plantilla de issue correspondiente:

- **[Reporte de Bug](https://github.com/Aroca89/roca_shield/issues/new?template=bug_report.yml)** — Algo no funciona correctamente
- **[Solicitud de Funcionalidad](https://github.com/Aroca89/roca_shield/issues/new?template=feature_request.yml)** — Nueva funcionalidad o mejora

> Los issues en blanco están deshabilitados. Debes usar una plantilla.

Describe el problema o la propuesta con claridad. Cuanto más contexto proporciones, más rápida será la revisión.

---

## Paso 2: Esperar la Aprobación

Un mantenedor revisará tu issue y le asignará una de estas etiquetas:

| Etiqueta | Significado |
|-------|---------|
| `status:needs-review` | Se añade automáticamente al abrir el issue |
| `status:approved` | Aprobado por un mantenedor — ya puedes abrir un PR |

**No abras un PR hasta que tu issue tenga la etiqueta `status:approved`.** Los PRs sin un issue aprobado se cerrarán automáticamente.

---

## Paso 3: Abrir un Pull Request

Una vez que tu issue tenga `status:approved`:

1. **Haz un fork** del repositorio
2. **Crea una rama** desde `main` con un nombre descriptivo:
   ```bash
   git checkout -b feat/add-github-models-provider
   git checkout -b fix/hooks-marker-injection
   ```
3. **Realiza tus cambios** — consulta [Configuración del Entorno de Desarrollo](#configuración-del-entorno-de-desarrollo) más abajo
4. **Abre un PR** en GitHub
5. **Vincula tu issue** en el cuerpo del PR:
   ```
   Closes #42
   ```
6. **Añade una etiqueta `type:*`** a tu PR (consulta [Sistema de Etiquetas](#sistema-de-etiquetas))

---

## Paso 4: Verificaciones Automáticas del PR

Se ejecutan dos conjuntos de verificaciones automáticamente en cada PR:

### Validación del PR (`.github/workflows/pr-check.yml`)

| Verificación | Qué valida |
|-------|------------------|
| Check Issue Reference | El cuerpo del PR contiene `Closes/Fixes/Resolves #N` |
| Check Issue Has `status:approved` | El issue vinculado fue aprobado por un mantenedor |
| Check PR Has `type:*` Label | El PR tiene exactamente una etiqueta `type:*` |

### Tests de CI (`.github/workflows/ci.yml`)

| Verificación | Comando |
|-------|---------|
| Lint | `make ci-lint` |
| Tests Unitarios | `make ci-unit` |
| Tests de Integración | `make ci-integration` |
| Enterprise Overlay | `make ci-enterprise` |
| Docs/Template Sync | `make ci-docs-sync` |

Chequeos requeridos canónicos (alineados con `ops/ci/required-checks.json`):

- `lint` | CI: `Lint` | Local: `make ci-lint`
- `unit` | CI: `Unit Tests` | Local: `make ci-unit`
- `integration` | CI: `Integration Tests` | Local: `make ci-integration`
- `enterprise` | CI: `Enterprise Overlay` | Local: `make ci-enterprise`
- `docs_sync` | CI: `Docs/Template Sync` | Local: `make ci-docs-sync`

**Todas las verificaciones deben pasar antes de que un PR pueda fusionarse.**

---

## Sistema de Etiquetas

### Etiquetas de Tipo

Se aplican a los PRs para categorizar el cambio:

| Etiqueta | Cuándo usarla |
|-------|-------------|
| `type:bug` | Corrige un bug |
| `type:feature` | Añade una nueva funcionalidad o mejora |
| `type:docs` | Cambios únicamente en la documentación |
| `type:refactor` | Refactorización de código sin cambio de comportamiento |
| `type:chore` | Mantenimiento: dependencias, CI, herramientas |
| `type:breaking-change` | Cambio incompatible (usa también `!` en el tipo de commit) |

### Etiquetas de Estado

Las asignan los mantenedores a los issues:

| Etiqueta | Significado |
|-------|---------|
| `status:needs-review` | En espera de revisión por un mantenedor |
| `status:approved` | Aprobado — se puede abrir un PR |

### Etiquetas de Prioridad

| Etiqueta | Significado |
|-------|---------|
| `priority:high` | Bloqueante o crítico |
| `priority:medium` | Importante pero no urgente |
| `priority:low` | Deseable pero no prioritario |

---

## Reglas del PR

- **Alcance enfocado** — un issue por PR, sin cambios no relacionados
- **Commits convencionales** — consulta [Formato de Commit Convencional](#formato-de-commit-convencional) más abajo
- **Ejecuta los tests localmente** antes de hacer push — no abras un PR que rompa el CI
- **Actualiza la documentación** si tu cambio afecta el comportamiento o añade comandos
- **Sin Co-Authored-By** — no añadas atribución de IA a los commits

---

## Formato de Commit Convencional

```
<type>(<scope>): <short description>

[optional body]

Closes #<issue>
```

### Ejemplos

```bash
feat(providers): add GitHub Models provider support
fix(hooks): resolve marker injection in existing hooks
docs(contributing): add label system documentation
refactor(cache): extract hash computation to lib function
chore(deps): bump ShellSpec version in CI
fix!: change hook marker format (breaking change)
```

Scopes: `providers`, `hooks`, `cache`, `cli`, `ci`, `config`, `docs`

Para cambios incompatibles, añade `!` después del tipo: `feat!:`, `fix!:`

---

## Configuración del Entorno de Desarrollo

```bash
# Clonar el repositorio
git clone git@github.com:Aroca89/roca_shield.git
cd roca_shield

# Instalar ShellSpec (macOS)
brew install shellspec

# Instalar ShellSpec (Linux)
curl -fsSL https://git.io/shellspec | sh -s -- --yes

# Ejecutar todos los tests
make test

# Ejecutar el linter
make lint
```

---

## Tests

```bash
# Ejecutar todos los tests
make test

# Paridad local con checks requeridos de CI
make ci-parity

# Solo lint (ShellCheck)
make lint

# Solo tests unitarios
shellspec spec/unit

# Tests de integración
shellspec spec/integration/commands_spec.sh

# Archivo de test específico
shellspec spec/unit/cache_spec.sh

# Test específico por número de línea
shellspec spec/unit/cache_spec.sh:42

# Salida detallada
shellspec --format documentation
```

Los tests se encuentran en:
- `spec/unit/` — tests rápidos con mocks, sin dependencias externas
- `spec/integration/` — tests que requieren un repositorio git real o un entorno configurado

Toda nueva funcionalidad y corrección de bugs debe incluir tests.
