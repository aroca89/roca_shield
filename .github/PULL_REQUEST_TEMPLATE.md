<!--
  IMPORTANTE: Los PRs sin un issue vinculado se CERRARÁN automáticamente.
  Este proyecto sigue un flujo de trabajo estricto basado en issues:

  1. Abre un issue describiendo el bug o la funcionalidad
  2. Espera a que un mantenedor añada `status:approved`
  3. ENTONCES abre este PR vinculando ese issue

  Saltarse cualquiera de estos pasos = PR cerrado sin revisión.
-->

## Issue vinculado

Closes #<!-- número del issue aquí -->

## Tipo de PR

<!-- Marca el que aplique. Los PRs sin una etiqueta type:* fallarán en la verificación automatizada. -->

- [ ] `type:bug` — Corrección de bug
- [ ] `type:feature` — Nueva funcionalidad o mejora
- [ ] `type:docs` — Cambios solo en documentación
- [ ] `type:refactor` — Refactorización de código (sin cambio de comportamiento)
- [ ] `type:chore` — Mantenimiento (dependencias, CI, herramientas)
- [ ] `type:breaking-change` — Cambio incompatible (añadir `!` al tipo de commit)

## Resumen

<!-- 2-4 oraciones: ¿qué hace este PR y por qué? -->

## Cambios

| Archivo | Cambio |
|---------|--------|
| `bin/ahs` | |
| `lib/` | |
| `spec/` | |

## Plan de pruebas

<!-- Marca todos los que apliquen y describe lo que probaste -->

- [ ] `make lint` (ShellCheck) pasa localmente
- [ ] `make test` pasa localmente (todas las pruebas unitarias)
- [ ] `shellspec spec/unit` pasa
- [ ] `shellspec spec/integration/commands_spec.sh` pasa
- [ ] Pruebas manuales: <!-- describe lo que probaste manualmente -->

## Verificaciones automatizadas

Las siguientes verificaciones se ejecutan automáticamente en cada PR:

| Verificación | Valida |
|--------------|--------|
| Check Issue Reference | El cuerpo del PR contiene `Closes/Fixes/Resolves #N` |
| Check Issue Has `status:approved` | El issue vinculado fue aprobado por un mantenedor |
| Check PR Has `type:*` Label | El PR tiene exactamente una etiqueta `type:*` |
| Lint | `make ci-lint` pasa |
| Unit Tests | `make ci-unit` pasa |
| Integration Tests | `make ci-integration` pasa |
| Enterprise Overlay | `make ci-enterprise` pasa |
| Docs/Template Sync | `make ci-docs-sync` pasa |

Chequeos requeridos canónicos (alineados con `ops/ci/required-checks.json`):

- `lint` | CI: `Lint` | Local: `make ci-lint`
- `unit` | CI: `Unit Tests` | Local: `make ci-unit`
- `integration` | CI: `Integration Tests` | Local: `make ci-integration`
- `enterprise` | CI: `Enterprise Overlay` | Local: `make ci-enterprise`
- `docs_sync` | CI: `Docs/Template Sync` | Local: `make ci-docs-sync`

## Lista de verificación del contribuidor

- [ ] He vinculado el issue arriba con `Closes #N`
- [ ] El issue vinculado tiene `status:approved`
- [ ] He añadido una etiqueta `type:*` a este PR
- [ ] `make lint` pasa (ShellCheck)
- [ ] `make ci-unit` pasa
- [ ] `make ci-integration` pasa
- [ ] `make ci-enterprise` pasa
- [ ] `make ci-docs-sync` pasa
- [ ] Las nuevas funciones/comandos tienen pruebas en `spec/`
- [ ] He seguido conventional commits (`feat:`, `fix:`, `docs:`, etc.)
- [ ] NO he añadido "Co-Authored-By" ni atribución de IA a los commits
- [ ] Los cambios incompatibles están documentados y usan `!` en el tipo de commit (`feat!:`, `fix!:`)

## Notas para revisores

<!-- Opcional: cualquier cosa a la que los revisores deban prestar especial atención, casos extremos o limitaciones conocidas -->
