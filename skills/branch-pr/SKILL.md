# Skill: ahs-branch-pr

## Propósito
Estandarizar la creación de ramas y el envío de PRs para el proyecto AHS.

## Cuándo Usar
Al crear un pull request, abrir un PR o preparar cambios para revisión.

## Nomenclatura de Ramas
Formato: `type/description` — validado por regex:

```
^(feat|fix|chore|docs|style|refactor|perf|test|build|ci|revert)\/[a-z0-9._-]+$
```

| Tipo | Ejemplo |
|------|---------|
| feat | `feat/ollama-streaming` |
| fix | `fix/hook-marker-injection` |
| docs | `docs/contributing-labels` |
| chore | `chore/update-shellspec` |
| refactor | `refactor/cache-lookup` |
| test | `test/integration-ci-mode` |
| ci | `ci/split-test-jobs` |
| style | `style/output-formatting` |
| perf | `perf/cache-lookup-speed` |
| build | `build/makefile-targets` |
| revert | `revert/broken-hook-change` |

**Reglas**: la descripción debe ser en minúsculas, solo `a-z`, `0-9`, `.`, `_`, `-`.

## Flujo de Trabajo del PR

1. Crear rama desde main: `git checkout -b type/description main`
2. Realizar cambios siguiendo los skills relevantes (shellcheck-standards, testing-coverage)
3. Ejecutar validación: `make lint && make test`
4. Subir rama: `git push -u origin type/description`
5. Crear PR: `gh pr create --title "type(scope): description" --body "..."`

## Formato del Título del PR
Debe coincidir con la regex de conventional commits:

```
^(build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test)(\([a-z0-9\._-]+\))?!?: .+
```

Scopes válidos: `providers`, `hooks`, `cache`, `cli`, `ci`, `config`, `install`

Ejemplos:
- `feat(providers): add GitHub Models provider support`
- `fix: crash on startup`
- `fix!: change hook marker format`

## Plantilla del Cuerpo del PR
```
## Summary
<!-- ¿Qué hace este PR? -->

## Changes
-

## Testing
- [ ] `make lint` pasa correctamente
- [ ] `make test` pasa correctamente

Closes #N
```

## Reglas Críticas
- Todo PR DEBE enlazar un issue aprobado: `Closes #N` en el cuerpo
- Todo PR DEBE tener exactamente una etiqueta `type:*`
- NUNCA incluir trailers `Co-Authored-By` de ningún tipo
- Ejecutar `make lint && make test` antes de subir — sin excepciones
- Los PRs contra issues no aprobados serán cerrados sin revisión

## Recetario

| Si... | Entonces... | Ejemplo |
|-------|-------------|---------|
| Creando un PR de corrección de bug | rama: `fix/description`, etiqueta: `type:bug` | `fix/cache-hash-collision` |
| Creando un PR de funcionalidad | rama: `feat/description`, etiqueta: `type:feature` | `feat/github-models-provider` |
| Creando un PR de documentación | rama: `docs/description`, etiqueta: `type:docs` | `docs/installation-windows` |
| Creando un PR de refactorización | rama: `refactor/description`, etiqueta: `type:refactor` | `refactor/provider-dispatch` |
| Creando un PR de tests | rama: `test/description`, etiqueta: `type:test` | `test/hook-injection-edge-cases` |
