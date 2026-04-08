# Skill: ahs-testing-coverage

## Propósito
Asegurar la cobertura de tests para todos los cambios de comportamiento en AHS.

## Cuándo Usar
Al implementar cambios de comportamiento en cualquier script (`bin/ahs`, `lib/*.sh`).

## Framework
ShellSpec — https://shellspec.info/

## Estructura de Tests

```
spec/
├── unit/           # Tests de funciones aisladas (sin llamadas externas)
│   ├── cache_spec.sh
│   └── providers_spec.sh
├── integration/    # Tests completos de comandos + hooks + modo CI
│   └── commands_spec.sh
├── support/        # Helpers compartidos, fixtures
└── spec_helper.sh  # Configuración global
```

**Tests unitarios** → prueban funciones de `lib/cache.sh`, `lib/providers.sh` de forma aislada.
**Tests de integración** → prueban comandos del CLI `ahs`, inyección de hooks, modo CI de extremo a extremo.

## Ejecutar Tests

| Comando | Qué Hace |
|---------|----------|
| `make test` | Ejecutar todos los tests |
| `shellspec spec/unit` | Solo tests unitarios |
| `shellspec spec/integration/commands_spec.sh` | Solo tests de integración |
| `shellspec spec/unit/cache_spec.sh:65` | Test individual en la línea 65 |
| `shellspec --format documentation` | Salida detallada con nombres |

## Reglas Críticas
- Toda funcionalidad o corrección de bug DEBE incluir tests — sin excepciones
- Usar bloques `setup`/`cleanup` con directorios temporales para aislamiento de tests
- Mockear comandos externos (proveedores, git) en tests unitarios — nunca llamar a proveedores reales
- Los tests de Ollama se saltan automáticamente cuando no hay servidor ejecutándose (usar `skip_if_no_ollama`)
- Ejecutar `make test` antes de cada push

## Patrones de ShellSpec

```bash
# Estructura básica
Describe 'function_name'
  setup() { ... }
  cleanup() { ... }

  It 'does something'
    When call function_name arg
    The status should be success
    The output should include "expected"
  End
End

# Aserción personalizada (usar Assert para comparaciones, no The status directamente)
It 'returns a count less than 10'
  When call get_count
  The output should be present
  Assert [ "$(get_count)" -lt 10 ]
End

# Saltar condicionalmente
skip_if_no_ollama() {
  ! curl -s http://localhost:11434/api/tags >/dev/null 2>&1 && \
    skip "Ollama not running"
}
```

## Errores Comunes
- `The status should be success` SOLO funciona después de `When run` o `When call`
- Usar `Assert [ "$a" -lt "$b" ]` para comparaciones numéricas, no `The value`
- Los directorios temporales deben crearse en `setup` y eliminarse en `cleanup`
- Cargar scripts con rutas absolutas o mediante `$SHELLSPEC_ROOT`

## Recetario

| Si... | Entonces... |
|-------|-------------|
| Añadiendo una nueva función de librería | Añadir test unitario en `spec/unit/` |
| Añadiendo un nuevo flag del CLI | Añadir test de integración en `spec/integration/` |
| Corrigiendo un bug de caché | Añadir test de regresión en el caso que falla |
| Cambiando el comportamiento de hooks | Añadir/actualizar test de integración para inyección de hooks |
| Añadiendo un proveedor | Añadir test unitario con mock + test de integración con skip |
