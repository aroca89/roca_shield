# Resolución de Problemas

> Volver al [README](../README.md)

Problemas comunes y sus soluciones.

---

## "ahs: command not found"

El binario `ahs` no está en tu PATH.

```bash
# Verificar dónde fue instalado
ls ~/bin/ahs ~/.local/bin/ahs /usr/local/bin/ahs 2>/dev/null

# Agregar al PATH (elige el que exista)
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

---

## "No provider configured"

Necesitas configurar un proveedor en tu archivo de configuración.

```bash
# Crear configuración
ahs init

# Editar .ahs y establecer PROVIDER
# Ejemplo: PROVIDER="claude"
```

O usa una variable de entorno:

```bash
export AHS_PROVIDER="claude"
```

---

## "Rules file not found: AGENTS.md"

Crea un archivo `AGENTS.md` en la raíz de tu proyecto con tus estándares de codificación.

```bash
# Inicio rápido
echo "# Code Review Rules" > AGENTS.md
echo "" >> AGENTS.md
echo "- Follow project naming conventions" >> AGENTS.md
echo "- Use structured error handling" >> AGENTS.md
```

---

## "Provider timed out"

El proveedor de IA no respondió a tiempo.

**Soluciones:**
1. Aumentar el timeout: `TIMEOUT="600"` en `.ahs`
2. Revisar menos archivos a la vez
3. Verificar el estado del proveedor (caída de la API?)
4. Probar con un proveedor diferente

---

## "Could not determine review status"

La respuesta de la IA no incluyó `STATUS: PASSED` ni `STATUS: FAILED`.

**Soluciones:**
1. Intentar de nuevo (las respuestas de la IA pueden variar)
2. Establecer `STRICT_MODE="false"` para permitir respuestas ambiguas
3. Verificar si tu archivo de reglas es demasiado complejo

---

## El Hook No Se Ejecuta

```bash
# Verificar si el hook está instalado
cat .git/hooks/pre-commit

# Verificar permisos
ls -la .git/hooks/pre-commit

# Reinstalar
ahs uninstall
ahs install
```

---

## Problemas de Caché

```bash
# Limpiar caché del proyecto
ahs cache clear

# Limpiar toda la caché
ahs cache clear-all

# Ejecutar sin caché
ahs run --no-cache
```

---

## Problemas Específicos de Windows

### Finales de Línea
Asegúrate de que tu configuración `.ahs` usa finales de línea Unix (LF, no CRLF).

```bash
# Corregir con dos2unix
dos2unix .ahs
```

### Problemas de PATH
En Git Bash, agrega a `~/.bashrc`:

```bash
export PATH="$HOME/bin:$PATH"
```

---

## Obtener Ayuda

1. Consulta la [documentación](.) para información detallada
2. Busca en los [issues existentes](https://github.com/Aroca89/roca_shield/issues)
3. Abre un [reporte de bug](https://github.com/Aroca89/roca_shield/issues/new?template=bug_report.yml) con:
   - `ahs version`
   - Sistema operativo y shell
   - Proveedor en uso
   - Mensaje de error exacto
