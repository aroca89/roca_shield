# Registro de Cambios

Todos los cambios notables de AutomationHub Shield se documentarán en este archivo.

## [1.0.0] - 2026-03-20

### Agregado
- Versión inicial de AutomationHub Shield
- Revisión de código agnóstica de proveedor: Claude, Gemini, Codex, OpenCode, Ollama, LM Studio, GitHub Models
- Caché inteligente de archivos basada en SHA256
- Modo de revisión de PR con opción de solo diferencias
- Modo CI para GitHub Actions / Azure Pipelines
- Soporte multiplataforma: macOS, Linux, Windows (Git Bash), WSL
- Patrones de archivos configurables y exclusiones
- Timeout con indicador de progreso animado
- Sistema de marcadores de hook para instalación/desinstalación limpia
- Soporte para hook commit-msg
- 6 skills del ecosistema: branch-pr, commit-hygiene, docs-alignment, issue-creation, shellcheck-standards, testing-coverage
- Suite completa de documentación
- CI con GitHub Actions (lint + pruebas unitarias + pruebas de integración)
- Flujo de validación de PR (cumplimiento de issue-first)
- Plantillas de issues (reporte de bugs, solicitud de funcionalidades)
