# Skill: ahs-docs-alignment

## Propósito
Mantener la documentación sincronizada con cada cambio de código y flujo de trabajo en AHS.

## Cuándo Usar
Cualquier cambio de código o flujo de trabajo que afecte el comportamiento para usuarios o contribuidores.

## Mapa de Documentación

| Archivo | Cubre |
|---------|-------|
| `README.md` | Instalación, uso, flags del CLI, proveedores, ejemplos |
| `CONTRIBUTING.md` | Configuración de desarrollo, flujo de contribución, etiquetas, testing, proceso de PR |

## Reglas de Cambio → Documentación

| Si cambias... | Actualiza... |
|---------------|-------------|
| Un flag del CLI (añadir, eliminar, renombrar) | `README.md` — tabla de flags + ejemplos |
| Un proveedor (añadir, eliminar, cambiar comportamiento) | `README.md` + `CONTRIBUTING.md` |
| El flujo de contribución | `CONTRIBUTING.md` |
| El sistema de etiquetas | `CONTRIBUTING.md` |
| La estructura de tests o comandos de test | `CONTRIBUTING.md` |
| El comportamiento de instalación/desinstalación | `README.md` |
| El formato de configuración `.ahs` | `README.md` |
| El comportamiento de hooks o formato de marcadores | `README.md` + `CONTRIBUTING.md` |
| El comportamiento del modo CI (`--ci`) | `README.md` |

## Reglas Críticas
- NUNCA referenciar flags del CLI, comandos o scripts que no existan en el código
- NUNCA dejar que un PR que cambie comportamiento se publique sin actualizar la documentación
- La documentación debe describir el estado FINAL, no el camino recorrido ("ahora soporta X" es incorrecto)
- Los ejemplos de código en la documentación deben estar probados y ser precisos
- Los PRs que cambien comportamiento sin actualizar la documentación deben ser rechazados en revisión

## Lista de Verificación
Antes de enviar un PR con cambios de código:

```
[ ] ¿Este cambio afecta algún flag del CLI?          → actualizar README.md
[ ] ¿Este cambio afecta el comportamiento
    de proveedores?                                   → actualizar README.md + CONTRIBUTING.md
[ ] ¿Este cambio afecta el flujo de contribución
    o las etiquetas?                                  → actualizar CONTRIBUTING.md
[ ] ¿Este cambio añade/elimina una opción
    de configuración?                                 → actualizar README.md
[ ] ¿Son todos los ejemplos de código en la
    documentación aún precisos tras este cambio?      → verificar manualmente
```

## Antipatrones

```
# MAL — README todavía muestra el nombre antiguo del flag
README: --cache-dir
Code: --cache-path  ← fue renombrado

# MAL — la documentación referencia un script inexistente
README: "run setup.sh to configure"  ← setup.sh no existe

# MAL — proveedor faltante en la lista
README: "Supports: Claude, Gemini, Codex"  ← Ollama fue añadido pero no está listado
```

## Recetario

| Si... | Entonces... |
|-------|-------------|
| Añadiendo un nuevo proveedor | Añadirlo a la tabla de proveedores del README + configuración de desarrollo en CONTRIBUTING |
| Renombrando un flag del CLI | Buscar el nombre antiguo del flag en README, actualizar todas las ocurrencias |
| Cambiando el flujo de PR | Actualizar la sección de pasos de contribución en CONTRIBUTING.md |
| Añadiendo un nuevo target de make | Añadir a la sección de comandos de desarrollo en CONTRIBUTING.md |
