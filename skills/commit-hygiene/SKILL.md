# Skill: ahs-commit-hygiene

## Propósito
Aplicar conventional commits y mantener un historial limpio y legible para AHS.

## Cuándo Usar
En cualquier creación de commit, revisión o limpieza de rama.

## Formato
```
type(scope): description
```

Validado por regex:
```
^(build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test)(\([a-z0-9\._-]+\))?!?: .+
```

## Tipos Válidos

| Tipo | Uso |
|------|-----|
| feat | Nueva funcionalidad o comportamiento |
| fix | Corrección de bug |
| docs | Solo documentación |
| chore | Mantenimiento, dependencias, herramientas |
| refactor | Reestructuración sin cambio de comportamiento |
| test | Añadir o corregir tests |
| ci | Cambios en pipeline CI/CD |
| style | Formato, espacios en blanco, sin cambio de lógica |
| perf | Mejora de rendimiento |
| build | Sistema de build, cambios en Makefile |
| revert | Revertir un commit anterior |

## Scopes Válidos para AHS

| Scope | Cubre |
|-------|-------|
| providers | `lib/providers.sh`, cualquier integración de proveedor de IA |
| hooks | Sistema de hooks, inyección de marcadores, lógica de pre-commit |
| cache | `lib/cache.sh`, lógica de hash |
| cli | Flags de `bin/ahs`, parsing de argumentos, salida |
| ci | Workflows de GitHub Actions |
| config | Parsing del archivo de configuración `.ahs` |
| install | `install.sh`, `uninstall.sh` |

## Reglas Críticas
- NUNCA añadir trailers `Co-Authored-By` ni ninguna atribución de IA
- Un cambio lógico por commit — nada de "add X and fix Y and update docs"
- Usar modo imperativo: "add" no "added", "fix" no "fixed"
- Referenciar números de issue cuando sea relevante: `feat(providers): add GitHub Models support (#12)`
- Mantener la línea de asunto en 72 caracteres o menos
- Si un commit necesita explicación, añadir un cuerpo separado por una línea en blanco

## Ejemplos

```
feat(providers): add GitHub Models provider support
fix(hooks): resolve marker injection in existing hooks
fix(cache): handle hash collision on empty files
test(cache): add unit tests for hash invalidation
test(hooks): add integration tests for marker injection
refactor(cli): extract provider dispatch to lib/providers.sh
ci: split unit and integration test jobs
docs(contributing): add label system documentation
chore: update shellspec to 0.28.1
```

## Antipatrones

```
# MAL — vago
update stuff

# MAL — atribución de IA
feat: add feature

Co-Authored-By: Claude <claude@anthropic.com>

# MAL — múltiples cambios
feat(providers): add ollama and fix hook bug and update readme

# MAL — tiempo pasado
fix(cache): fixed the hash collision
```
