# Skill: ahs-shellcheck-standards

## Propósito
Mantener la calidad y portabilidad de los scripts de shell en todos los scripts bash de AHS.

## Cuándo Usar
Al escribir o modificar scripts bash en `bin/` o `lib/`.

## Ejecutar ShellCheck

```bash
# Mediante make (preferido)
make lint

# Directo (coincide con la configuración de CI)
shellcheck -x -e SC1090,SC1091,SC2162,SC2129 bin/ahs lib/*.sh
```

Todo código nuevo debe pasar `make lint` antes de subirse.

## Exclusiones Aceptadas

| Código | Regla | Por qué AHS lo excluye |
|--------|-------|------------------------|
| SC1090 | Can't follow non-constant source | AHS usa rutas dinámicas para cargar librerías |
| SC1091 | Not following sourced file | Igual — carga dinámica de librerías |
| SC2162 | read without -r | AHS maneja intencionalmente la entrada con barras invertidas |
| SC2129 | Use { } >> file | Preferencia de estilo — las redirecciones individuales son más claras aquí |

NO añadir nuevas exclusiones sin justificación en un comentario del PR.

## Reglas Críticas

### Entrecomillado
```bash
# BIEN — siempre entrecomillar variables
echo "$var"
"$cmd" "$arg"

# MAL — sin comillas
echo $var
$cmd $arg
```

### Condicionales
```bash
# BIEN — usar [[ ]] en bash
[[ "$var" == "value" ]]
[[ -f "$file" ]]

# MAL — usar [ ] solo para compatibilidad POSIX
[ "$var" = "value" ]
```

### Variables de Función
```bash
# BIEN — siempre local
my_function() {
  local result
  result="something"
}

# MAL — se filtra al ámbito global
my_function() {
  result="something"
}
```

### Sin eval
```bash
# MAL — nunca
eval "$user_input"

# Si crees que necesitas eval, no lo necesitas. Usa arrays o expansión de parámetros.
```

### Portabilidad macOS vs Linux
```bash
# sed -i se comporta de forma diferente
# macOS requiere una extensión (incluso cadena vacía)
sed -i '' 's/foo/bar/' file        # macOS
sed -i 's/foo/bar/' file           # Linux

# Patrón de AHS — detectar y bifurcar:
if [[ "$OSTYPE" == "darwin"* ]]; then
  sed -i '' 's/foo/bar/' "$file"
else
  sed -i 's/foo/bar/' "$file"
fi
```

## Correcciones Comunes

| Advertencia de ShellCheck | Corrección |
|--------------------------|------------|
| SC2086: double quote | Añadir `"$var"` alrededor de la variable |
| SC2181: check $? | Reemplazar `if [ $? -eq 0 ]` con `if command; then` |
| SC2155: declare + assign | Separar: `local var; var=$(cmd)` |
| SC2206: word splitting | Usar `read -ra arr <<< "$str"` |

## Recetario

| Si... | Entonces... |
|-------|-------------|
| Escribiendo una nueva función | Añadir `local` para cada variable, entrecomillar cada expansión |
| Usando `sed -i` | Añadir verificación de compatibilidad macOS/Linux |
| Leyendo entrada del usuario | Usar `read -r` a menos que el manejo de barras invertidas sea intencional |
| Escribiendo un bucle sobre archivos | Usar `while IFS= read -r line` o glob, nunca `ls` |
