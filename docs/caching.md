# Caché Inteligente

> Volver al [README](../README.md)

AHS incluye un sistema de caché inteligente para acelerar las revisiones omitiendo archivos que no han cambiado.

---

## Cómo Funciona

```
┌─────────────────────────────────────────────────────────────────┐
│                        Cache Logic                               │
├─────────────────────────────────────────────────────────────────┤
│  1. Hash AGENTS.md + .ahs config                                │
│     └─► If changed → Invalidate ALL cache                       │
│                                                                  │
│  2. For each staged file:                                        │
│     └─► Hash file content                                        │
│         └─► If hash exists in cache with PASSED → Skip          │
│         └─► If not cached → Send to AI for review               │
│                                                                  │
│  3. After PASSED review:                                         │
│     └─► Store file hash in cache                                │
└─────────────────────────────────────────────────────────────────┘
```

---

## Invalidación de Caché

La caché se invalida automáticamente cuando:

| Cambio                          | Efecto                                    |
| ------------------------------- | ----------------------------------------- |
| El contenido del archivo cambia | Solo se vuelve a revisar ese archivo       |
| `AGENTS.md` cambia              | **Todos los archivos** se vuelven a revisar |
| La configuración `.ahs` cambia  | **Todos los archivos** se vuelven a revisar |

---

## Comandos de Caché

```bash
# Verificar estado de la caché
$ ahs cache status

Cache Status:

  Cache directory: ~/.cache/ahs/a1b2c3d4...
  Cache validity: Valid
  Cached files: 12
  Cache size: 4.0K

# Limpiar caché del proyecto
$ ahs cache clear
✅ Cleared cache for current project

# Limpiar toda la caché (todos los proyectos)
$ ahs cache clear-all
✅ Cleared all cache data
```

---

## Ubicación de la Caché

| Plataforma | Ubicación                             |
| ---------- | ------------------------------------- |
| Linux      | `~/.cache/ahs/`                       |
| macOS      | `~/.cache/ahs/`                       |
| Windows    | `%LOCALAPPDATA%/ahs/cache/`           |

Se puede sobreescribir con la variable de entorno `XDG_CACHE_HOME`.

---

## Desactivar la Caché

```bash
# Una vez: omitir la caché para esta revisión
ahs run --no-cache

# Siempre: la caché se desactiva automáticamente en modo CI y PR
ahs run --ci          # cache disabled
ahs run --pr-mode     # cache disabled
```
