<p align="center">
  <strong>Revisión de código con IA, agnóstica de proveedor</strong><br>
  Usa Claude, Gemini, Codex, OpenCode, Ollama, LM Studio, GitHub Models o cualquier IA para aplicar tus estándares de código.<br>
  Sin dependencias. Bash puro. Funciona en cualquier lugar.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/version-1.0.0-blue.svg" alt="Versión">
  <img src="https://img.shields.io/badge/license-MIT-green.svg" alt="Licencia">
  <img src="https://img.shields.io/badge/bash-5.0%2B-orange.svg" alt="Bash">
  <img src="https://img.shields.io/badge/platforms-macOS%20%7C%20Linux%20%7C%20Windows-lightgrey.svg" alt="Plataformas">
  <img src="https://img.shields.io/badge/PRs-welcome-brightgreen.svg" alt="PRs bienvenidos">
</p>

<p align="center">
  <a href="#-instalación">Instalación</a> •
  <a href="#-inicio-rápido">Inicio rápido</a> •
  <a href="#-proveedores">Proveedores</a> •
  <a href="#-comandos">Comandos</a> •
  <a href="#-documentación">Docs</a>
</p>

---

## ¿Por qué?

Tienes estándares de código. Tu equipo los ignora. Las revisiones de código detectan los problemas demasiado tarde.

**AHS** se ejecuta en cada commit, validando los archivos en staging contra tu `AGENTS.md`. Como tener un desarrollador senior revisando cada línea antes de que llegue al repositorio.

```
┌─────────────────┐     ┌──────────────┐     ┌─────────────────┐
│   git commit    │ ──▶ │  AI Review   │ ──▶ │  Pass/Fail      │
│  (staged files) │     │  (any LLM)   │     │  (with details) │
└─────────────────┘     └──────────────┘     └─────────────────┘
```

- **Agnóstico de proveedor** — Claude, Gemini, Codex, OpenCode, Ollama, LM Studio, GitHub Models
- **Sin dependencias** — Bash puro, no requiere Node/Python/Go
- **Nativo de Git** — Hook pre-commit estándar
- **Caché inteligente** — Omite archivos sin cambios
- **Modo PR** — Revisa PRs completos, no solo el último commit
- **Multiplataforma** — macOS, Linux, Windows (Git Bash), WSL

---

## Instalación

### Manual

```bash
git clone https://github.com/Aroca89/roca_shield.git
cd roca_shield
./install.sh
```

### Windows (Git Bash)

```bash
git clone https://github.com/Aroca89/roca_shield.git
cd roca_shield
bash install.sh
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc
```

> **WSL** también está completamente soportado — no se necesita configuración especial.

---

## Inicio rápido

```bash
cd ~/your-project
ahs init                # Crear configuración .ahs
ahs install             # Instalar hook de git
# Edita .ahs para establecer tu PROVIDER
# Crea AGENTS.md con tus estándares de código
# Listo — cada commit será revisado
```

---

## Proveedores

| Proveedor | Valor de configuración | Instalación |
|-----------|----------------------|-------------|
| **Claude** | `claude` | [claude.ai/code](https://claude.ai/code) |
| **Gemini** | `gemini` | [gemini-cli](https://github.com/google-gemini/gemini-cli) |
| **Codex** | `codex` | `npm i -g @openai/codex` |
| **OpenCode** | `opencode` | [opencode.ai](https://opencode.ai) |
| **Ollama** | `ollama:<model>` | [ollama.ai](https://ollama.ai) |
| **LM Studio** | `lmstudio[:model]` | [lmstudio.ai](https://lmstudio.ai) |
| **GitHub Models** | `github:<model>` | [marketplace/models](https://github.com/marketplace/models) |

> Consulta [docs/providers.md](docs/providers.md) para ejemplos detallados y configuración.

---

## Comandos

| Comando | Descripción |
|---------|------------|
| `ahs init` | Crear configuración `.ahs` de ejemplo |
| `ahs install` | Instalar hook pre-commit |
| `ahs install --commit-msg` | Instalar hook commit-msg |
| `ahs uninstall` | Eliminar hooks |
| `ahs run` | Revisar archivos en staging |
| `ahs run --ci` | Revisar último commit (CI/CD) |
| `ahs run --pr-mode` | Revisar cambios completos del PR |
| `ahs run --no-cache` | Revisar ignorando caché |
| `ahs config` | Mostrar configuración |
| `ahs cache status` | Mostrar información de caché |
| `ahs version` | Mostrar versión |

> Consulta [docs/commands.md](docs/commands.md) para uso detallado.

---

## Documentación

| Tema | Descripción |
|------|------------|
| [Configuración](docs/configuration.md) | Archivo de configuración `.ahs`, opciones, jerarquía, variables de entorno |
| [Archivo de reglas](docs/rules-file.md) | Cómo escribir un `AGENTS.md` efectivo, buenas prácticas, enfoque por habilidades |
| [Proveedores](docs/providers.md) | Configuración detallada para cada proveedor de IA |
| [Comandos](docs/commands.md) | Referencia completa de comandos con ejemplos |
| [Caché](docs/caching.md) | Cómo funciona el caché inteligente, invalidación, comandos |
| [Integraciones](docs/integrations.md) | Husky, pre-commit, Lefthook, VS Code, CI/CD |
| [Ejemplos](docs/examples.md) | Guía práctica con casos reales, configuraciones de proyecto |
| [Solución de problemas](docs/troubleshooting.md) | Problemas comunes y soluciones |
| [Registro de cambios](docs/changelog.md) | Historial de versiones |
| [Contribuir](CONTRIBUTING.md) | Cómo contribuir (flujo de trabajo issue-first) |

---

## Ecosistema

AHS es parte del ecosistema **roca_AiHub**:

| Repositorio | Descripción |
|-------------|------------|
| [roca_skills](https://github.com/Aroca89/roca_skills) | Catálogo de habilidades para agentes de IA (UiPath, Azure DevOps, RPA) |
| [roca_teams](https://github.com/Aroca89/roca_teams) | Flujo de trabajo SDD multi-agente |
| **roca_shield** | Hook de revisión de código pre-commit (este repositorio) |
| [roca_engram](https://github.com/Aroca89/roca_engram) | Memoria persistente para agentes de IA |
| [roca_AiHub](https://github.com/Aroca89/roca_AiHub) | CLI instalador principal |

---

## Licencia

MIT © 2024-2026 roca_AiHub

<p align="center">
  <sub>Construido con dedicación por un equipo de automatización cansado de repetir los mismos comentarios en las revisiones de código</sub>
</p>
