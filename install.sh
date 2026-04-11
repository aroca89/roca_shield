#!/usr/bin/env bash

# ============================================================================
# AutomationHub Shield - Instalador
# ============================================================================
# Instala la herramienta CLI ahs en tu sistema
# ============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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
echo -e "${CYAN}${BOLD}  AutomationHub Shield - Instalador${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

is_truthy() {
  case "$1" in
    true|TRUE|True|1|yes|YES|on|ON)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

validate_enterprise_payload() {
  local lib_root="$1"
  local strict_required="$2"
  local overlay_requested="$3"

  local required_paths=(
    "enterprise/gate.sh"
    "enterprise/rules_engine.sh"
    "enterprise/bypass.sh"
    "enterprise/report.sh"
    "enterprise/validators/uipath_promotion.sh"
    "enterprise/schema/report.schema.json"
  )

  local missing=()
  local rel
  for rel in "${required_paths[@]}"; do
    if [[ ! -f "$lib_root/$rel" ]]; then
      missing+=("lib/$rel")
    fi
  done

  if [[ ${#missing[@]} -eq 0 ]]; then
    return 0
  fi

  local missing_joined
  missing_joined=$(printf '%s, ' "${missing[@]}")
  missing_joined="${missing_joined%, }"

  if is_truthy "$strict_required"; then
    echo -e "${RED}❌ EH-PKG-001 enterprise payload incompleto${NC}"
    echo "   Faltantes: $missing_joined"
    echo "   Remediación: reinstala desde un paquete completo o copia lib/enterprise/** completo."
    return 1
  fi

  echo -e "${YELLOW}⚠️  EH-PKG-001 enterprise payload incompleto (modo advertencia)${NC}"
  echo "   Faltantes: $missing_joined"
  echo "   Remediación: reinstala desde un paquete completo o copia lib/enterprise/** completo."

  if is_truthy "$overlay_requested"; then
    echo -e "${YELLOW}⚠️  ENTERPRISE_OVERLAY solicitado pero no disponible por payload incompleto.${NC}"
  fi
}

# Determine install location
if [[ "$AHS_OS" == "windows" ]]; then
    INSTALL_DIR="$HOME/bin"
    mkdir -p "$INSTALL_DIR"
elif [[ -w "/usr/local/bin" ]]; then
    INSTALL_DIR="/usr/local/bin"
elif [[ -d "$HOME/.local/bin" && -w "$HOME/.local/bin" ]]; then
    INSTALL_DIR="$HOME/.local/bin"
else
    INSTALL_DIR="$HOME/.local/bin"
    mkdir -p "$INSTALL_DIR"
fi

echo -e "${BLUE}ℹ️  Directorio de instalación: $INSTALL_DIR${NC}"
echo ""

if [[ ! -w "$INSTALL_DIR" ]]; then
    echo -e "${RED}❌ Sin permiso de escritura en $INSTALL_DIR${NC}"
    echo -e "${YELLOW}Corrige los permisos, por ejemplo:${NC}"
    echo "  sudo chown -R $USER:$USER $INSTALL_DIR"
    exit 1
fi

# Check if already installed
if [[ -f "$INSTALL_DIR/ahs" ]]; then
    echo -e "${YELLOW}⚠️  ahs ya está instalado${NC}"
    read -p "¿Reinstalar? (y/N): " confirm
    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Cancelado."
        exit 0
    fi
fi

# Crear directorio de librerías
if [[ "$AHS_OS" == "windows" ]]; then
    LIB_INSTALL_DIR="$HOME/bin/lib/ahs"
else
    LIB_INSTALL_DIR="$HOME/.local/share/ahs/lib"
fi
mkdir -p "$LIB_INSTALL_DIR"

# Copiar archivos
cp "$SCRIPT_DIR/bin/ahs" "$INSTALL_DIR/ahs"
cp "$SCRIPT_DIR/lib/providers.sh" "$LIB_INSTALL_DIR/providers.sh"
cp "$SCRIPT_DIR/lib/cache.sh" "$LIB_INSTALL_DIR/cache.sh"
cp "$SCRIPT_DIR/lib/pr_mode.sh" "$LIB_INSTALL_DIR/pr_mode.sh"
if [[ -d "$SCRIPT_DIR/lib/enterprise" ]]; then
  mkdir -p "$LIB_INSTALL_DIR/enterprise"
  cp -R "$SCRIPT_DIR/lib/enterprise/." "$LIB_INSTALL_DIR/enterprise/"
fi

# Actualizar ruta LIB_DIR en el script instalado
if [[ "$AHS_OS" == "macos" ]]; then
  sed -i '' "s|LIB_DIR=.*|LIB_DIR=\"$LIB_INSTALL_DIR\"|" "$INSTALL_DIR/ahs"
else
  sed -i "s|LIB_DIR=.*|LIB_DIR=\"$LIB_INSTALL_DIR\"|" "$INSTALL_DIR/ahs"
fi

# Hacer ejecutable
chmod +x "$INSTALL_DIR/ahs"
chmod +x "$LIB_INSTALL_DIR/providers.sh"
chmod +x "$LIB_INSTALL_DIR/cache.sh"
if [[ -d "$LIB_INSTALL_DIR/enterprise" ]]; then
  chmod +x "$LIB_INSTALL_DIR/enterprise"/*.sh 2>/dev/null || true
  chmod +x "$LIB_INSTALL_DIR/enterprise/validators"/*.sh 2>/dev/null || true
fi

AHS_ENTERPRISE_REQUIRED="${AHS_ENTERPRISE_REQUIRED:-false}"
ENTERPRISE_OVERLAY_REQUESTED="${ENTERPRISE_OVERLAY:-false}"
validate_enterprise_payload "$LIB_INSTALL_DIR" "$AHS_ENTERPRISE_REQUIRED" "$ENTERPRISE_OVERLAY_REQUESTED"

echo -e "${GREEN}✅ ahs instalado en $INSTALL_DIR${NC}"
echo ""

# Verificar si el directorio está en PATH
if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
  echo -e "${YELLOW}⚠️  $INSTALL_DIR no está en tu PATH${NC}"
  echo ""
  if [[ "$AHS_OS" == "windows" ]]; then
    echo "Añade esta línea a tu ~/.bashrc:"
    echo ""
    echo -e "  ${CYAN}export PATH=\"\$HOME/bin:\$PATH\"${NC}"
  else
    echo "Añade esta línea a tu ~/.bashrc o ~/.zshrc:"
    echo ""
    echo -e "  ${CYAN}export PATH=\"$INSTALL_DIR:\$PATH\"${NC}"
  fi
  echo ""
fi

echo -e "${BOLD}Primeros pasos:${NC}"
echo ""
echo "  1. Navega a tu proyecto:"
echo "     cd /ruta/a/tu/proyecto"
echo ""
echo "  2. Inicializa la configuración:"
echo "     ahs init"
echo ""
echo "  3. Crea tu AGENTS.md con los estándares de código"
echo ""
echo "  4. Instala el git hook:"
echo "     ahs install"
echo ""
echo "  5. ¡Listo! El hook se ejecutará en cada commit."
echo ""
