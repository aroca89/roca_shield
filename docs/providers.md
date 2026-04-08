# Proveedores

> Volver al [README](../README.md)

AHS soporta múltiples proveedores de IA. Configura tu proveedor preferido en `.ahs`.

---

## Claude (Recomendado)

```bash
PROVIDER="claude"
```

**Requisitos:** CLI de Claude Code instalada y autenticada.

```bash
# Instalar
# Visitar https://claude.ai/code

# Verificar
claude --version
```

---

## Gemini

```bash
PROVIDER="gemini"
```

**Requisitos:** CLI de Gemini instalada y autenticada.

```bash
# Instalar
npm install -g @anthropic-ai/gemini-cli

# Autenticar
gemini login

# Verificar
gemini whoami
```

---

## Codex

```bash
PROVIDER="codex"
```

**Requisitos:** CLI de OpenAI Codex instalada.

```bash
# Instalar
npm install -g @openai/codex

# Verificar
codex --version
```

---

## OpenCode

```bash
PROVIDER="opencode"
# O con un modelo específico:
PROVIDER="opencode:anthropic/claude-opus-4-5"
```

**Requisitos:** CLI de OpenCode instalada.

```bash
# Instalar desde https://opencode.ai

# Verificar
opencode --version
```

---

## Ollama (Local)

```bash
PROVIDER="ollama:llama3.2"
PROVIDER="ollama:codellama"
PROVIDER="ollama:deepseek-coder"
```

**Requisitos:** Ollama instalado con el modelo descargado.

```bash
# Instalar desde https://ollama.ai

# Descargar un modelo
ollama pull llama3.2

# Verificar
ollama list
```

**Ollama remoto:**
```bash
export OLLAMA_HOST="http://192.168.1.100:11434"
```

---

## LM Studio (Local)

```bash
PROVIDER="lmstudio"
# O con un modelo específico:
PROVIDER="lmstudio:qwen2.5-coder-7b-instruct"
```

**Requisitos:** LM Studio en ejecución con un modelo cargado.

```bash
# Instalar desde https://lmstudio.ai
# Iniciar el servidor local en LM Studio
# Endpoint por defecto: http://localhost:1234/v1
```

**Endpoint personalizado:**
```bash
export LMSTUDIO_HOST="http://192.168.1.100:1234/v1"
```

---

## GitHub Models

```bash
PROVIDER="github:gpt-4o"
PROVIDER="github:gpt-4.1"
PROVIDER="github:deepseek-r1"
```

**Requisitos:** CLI de GitHub autenticada.

```bash
# Instalar
brew install gh

# Autenticar
gh auth login

# Modelos disponibles: https://github.com/marketplace/models
```

---

## Comparación de Proveedores

| Proveedor | Coste | Velocidad | Calidad | Sin conexión |
|-----------|-------|-----------|---------|--------------|
| Claude | De pago | Rápido | Excelente | No |
| Gemini | Nivel gratuito | Rápido | Buena | No |
| Codex | De pago | Rápido | Buena | No |
| OpenCode | Variable | Variable | Buena | No |
| Ollama | Gratis | Variable | Buena | Sí |
| LM Studio | Gratis | Variable | Buena | Sí |
| GitHub Models | Nivel gratuito | Rápido | Buena | No |
