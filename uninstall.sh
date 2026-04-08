#!/usr/bin/env bash

# ============================================================================
# AutomationHub Shield - Desinstalador
# ============================================================================
# Elimina la herramienta CLI ahs de tu sistema
# ============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# OS detection
detect_os() {
  case "$(uname -s)" in
    Darwin*)          echo "macos" ;;
    MINGW*|MSYS*|CYGWIN*) echo "windows" ;;
    *)                echo "linux" ;;
  esac
}
AHS_OS=$(detect_os)

echo ""
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${CYAN}${BOLD}  AutomationHub Shield - Desinstalador${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# Buscar y eliminar binario
LOCATIONS=(
  "/usr/local/bin/ahs"
  "$HOME/.local/bin/ahs"
  "$HOME/bin/ahs"
)

FOUND=false
for loc in "${LOCATIONS[@]}"; do
  if [[ -f "$loc" ]]; then
    rm "$loc"
    echo -e "${GREEN}✅ Eliminado: $loc${NC}"
    FOUND=true
  fi
done

# Verificar ambas ubicaciones posibles de librerías
for lib_dir in "$HOME/.local/share/ahs" "$HOME/bin/lib/ahs"; do
  if [[ -d "$lib_dir" ]]; then
    rm -rf "$lib_dir"
    echo -e "${GREEN}✅ Eliminado: $lib_dir${NC}"
    FOUND=true
  fi
done

# Eliminar configuración global (opcional)
GLOBAL_CONFIG="$HOME/.config/ahs"
if [[ -d "$GLOBAL_CONFIG" ]]; then
  echo ""
  read -p "¿Eliminar configuración global ($GLOBAL_CONFIG)? (y/N): " confirm
  if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
    rm -rf "$GLOBAL_CONFIG"
    echo -e "${GREEN}✅ Eliminado: $GLOBAL_CONFIG${NC}"
  else
    echo -e "${YELLOW}⚠️  Configuración global conservada${NC}"
  fi
fi

if [[ "$FOUND" == false ]]; then
  echo -e "${YELLOW}⚠️  ahs no fue encontrado en este sistema${NC}"
fi

echo ""
echo -e "${BOLD}Nota:${NC} Las configuraciones de proyecto (.ahs) y git hooks"
echo "      no fueron eliminados. Elimínalos manualmente si es necesario."
echo ""
