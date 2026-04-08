# Skill: ahs-issue-creation

## Propósito
Estandarizar la creación de issues siguiendo el flujo de trabajo issue-first para AHS.

## Cuándo Usar
Al crear un issue en GitHub, reportar un bug o solicitar una funcionalidad.

## Flujo de Trabajo

1. Identificar el tipo de issue: bug o funcionalidad
2. Usar `gh issue create` con la plantilla correcta
3. Completar todos los campos obligatorios
4. Esperar la etiqueta `status:approved` antes de abrir cualquier PR

## Plantillas

AHS tiene dos plantillas — NUNCA crear issues en blanco (están deshabilitados):

| Plantilla | Comando | Cuándo Usar |
|-----------|---------|-------------|
| Reporte de bug | `gh issue create --template bug_report.yml` | Algo está roto |
| Solicitud de funcionalidad | `gh issue create --template feature_request.yml` | Algo falta |

## Requisitos del Reporte de Bug
Debe incluir:
- Versión de AHS: `ahs version`
- Shell (versión de bash: `bash --version`)
- SO (macOS/Linux/distro)
- Proveedor en uso (claude, gemini, codex, ollama)
- Pasos exactos de reproducción
- Comportamiento esperado vs comportamiento real

## Requisitos de Solicitud de Funcionalidad
Debe incluir:
- Descripción del problema (¿qué no puedes hacer hoy?)
- Solución propuesta
- Área afectada: `bin/ahs`, `lib/providers.sh`, `lib/cache.sh`, hooks, modo CI, config

## Ciclo de Vida del Issue
```
Created → status:needs-review → status:approved → (abrir PR)
                              → status:rejected  → (cerrado, sin PR)
```

Nunca abrir un PR para un issue sin `status:approved`.

## Reglas Críticas
- SIEMPRE usar `gh issue create` con una plantilla
- NUNCA crear issues en blanco — están deshabilitados intencionalmente
- Los reportes de bug DEBEN incluir la versión de AHS y el proveedor
- Las solicitudes de funcionalidad DEBEN describir el problema antes de la solución
- Los issues reciben `status:needs-review` automáticamente al crearse
- Esperar a que el mantenedor añada `status:approved` antes de crear un PR

## Recetario

| Si... | Entonces... | Ejemplo |
|-------|-------------|---------|
| Reportando un bug | Usar plantilla de reporte de bug, incluir versión + proveedor | La inyección de marcadores de hook falla en zsh |
| Solicitando una funcionalidad | Usar plantilla de solicitud de funcionalidad, describir el problema primero | No se puede usar ahs en Docker sin TTY |
| No estás seguro de qué plantilla usar | Por defecto usar solicitud de funcionalidad | Mejora de un comportamiento existente |
