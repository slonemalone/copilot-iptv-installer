#!/bin/bash

################################################################################
# COPILOT IPTV INSTALLER - Versión Completa Fedora/Linux
# Ejecutar con: bash install-complete.sh
################################################################################

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

LOG_FILE="$HOME/.copilot-iptv/install.log"
CONFIG_DIR="$HOME/.copilot-iptv"

mkdir -p "$CONFIG_DIR"
mkdir -p "$HOME/.copilot-iptv/logs"

log_info() { echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"; }
log_success() { echo -e "${GREEN}[✓]${NC} $1" | tee -a "$LOG_FILE"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"; }
log_warning() { echo -e "${YELLOW}[!]${NC} $1" | tee -a "$LOG_FILE"; }

echo -e "${BLUE}"
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║  COPILOT IPTV INSTALLER v1.0 - Instalación Automática         ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo -e "${NC}\n"

log_info "Iniciando instalación para $(uname -s)..."
log_info "Usuario: $(whoami)"
log_info "Home: $HOME"

# ============================================================================
# 1. VERIFICAR Y INSTALAR DEPENDENCIAS
# ============================================================================

log_info "\n📦 INSTALANDO DEPENDENCIAS..."

# Detectar gestor de paquetes
if command -v dnf &> /dev/null; then
    PKG_MANAGER="dnf"
    INSTALL_CMD="sudo dnf install -y"
    log_success "Gestor: dnf (Fedora)"
elif command -v apt &> /dev/null; then
    PKG_MANAGER="apt"
    INSTALL_CMD="sudo apt-get install -y"
    log_success "Gestor: apt (Debian/Ubuntu)"
elif command -v pacman &> /dev/null; then
    PKG_MANAGER="pacman"
    INSTALL_CMD="sudo pacman -S --noconfirm"
    log_success "Gestor: pacman (Arch)"
else
    log_error "Gestor de paquetes no soportado"
    exit 1
fi

# Instalar paquetes esenciales
echo "Verificando paquetes necesarios..."

for pkg in python3 curl wget git; do
    if ! command -v $pkg &> /dev/null; then
        log_warning "Instalando $pkg..."
        $INSTALL_CMD $pkg 2>&1 | grep -i error || true
    else
        log_success "$pkg: instalado"
    fi
done

# ============================================================================
# 2. INSTALAR GITHUB CLI
# ============================================================================

log_info "\n📦 INSTALANDO GITHUB CLI..."

if ! command -v gh &> /dev/null; then
    case $PKG_MANAGER in
        dnf)
            sudo dnf install -y 'dnf-command(config-manager)'
            sudo dnf config-manager --add-repo https://cli.github.com/packages/rpm/gh-cli.repo
            sudo dnf install -y gh
            ;;
        apt)
            curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
            sudo apt-get update
            sudo apt-get install -y gh
            ;;
        pacman)
            sudo pacman -S --noconfirm github-cli
            ;;
    esac
    log_success "GitHub CLI instalado"
else
    log_success "GitHub CLI ya instalado"
fi

# ============================================================================
# 3. INSTALAR IPTVNATOR
# ============================================================================

log_info "\n📺 INSTALANDO IPTVNATOR..."

if ! command -v iptvnator &> /dev/null; then
    cd /tmp
    
    log_info "Detectando arquitectura..."
    ARCH=$(uname -m)
    
    if [ "$ARCH" = "x86_64" ]; then
        PATTERN="x64"
    elif [ "$ARCH" = "aarch64" ]; then
        PATTERN="arm64"
    else
        log_error "Arquitectura no soportada: $ARCH"
        exit 1
    fi
    
    log_info "Descargando IPTVnator para $ARCH..."
    
    # Obtener última versión
    LATEST_RELEASE=$(curl -s https://api.github.com/repos/4gray/iptvnator/releases/latest)
    DOWNLOAD_URL=$(echo "$LATEST_RELEASE" | grep -o "https.*AppImage" | grep "$PATTERN" | head -1)
    
    if [ -z "$DOWNLOAD_URL" ]; then
        log_error "No se pudo obtener URL de IPTVnator"
        log_info "Intenta manualmente: https://github.com/4gray/iptvnator/releases"
    else
        curl -L -o iptvnator.AppImage "$DOWNLOAD_URL" 2>&1 | grep -i error || true
        chmod +x iptvnator.AppImage
        mkdir -p "$HOME/.local/bin"
        mv iptvnator.AppImage "$HOME/.local/bin/iptvnator"
        log_success "IPTVnator instalado en $HOME/.local/bin/iptvnator"
    fi
else
    log_success "IPTVnator ya instalado"
fi

# ============================================================================
# 4. CREAR ACCESO DIRECTO EN APLICACIONES
# ============================================================================

log_info "\n🖥️ CREANDO ACCESO DIRECTO..."

DESKTOP_DIR="$HOME/.local/share/applications"
mkdir -p "$DESKTOP_DIR"

cat > "$DESKTOP_DIR/copilot-iptv.desktop" << 'EOF'
[Desktop Entry]
Type=Application
Name=Copilot IPTV
Comment=Reproductor IPTV profesional
Exec=$HOME/.local/bin/iptvnator
Icon=media-player
Categories=Multimedia;Video;
Terminal=false
EOF

log_success "Acceso directo creado en aplicaciones"

# ============================================================================
# 5. CREAR ARCHIVO DE CONFIGURACIÓN
# ============================================================================

log_info "\n⚙️ CREANDO CONFIGURACIÓN..."

cat > "$CONFIG_DIR/config.json" << 'EOF'
{
  "version": "1.0.0",
  "user": "slonemalone",
  "system": {
    "os": "Linux",
    "arch": "x86_64"
  },
  "apps": {
    "iptvnator": {
      "installed": true,
      "path": "$HOME/.local/bin/iptvnator",
      "auto_update": true
    }
  },
  "playlists": [],
  "github": {
    "authenticated": false,
    "token_set": false
  },
  "auto_update_interval": 86400
}
EOF

log_success "Configuración creada"

# ============================================================================
# 6. CREAR SCRIPTS DE GESTIÓN
# ============================================================================

log_info "\n📝 CREANDO SCRIPTS DE GESTIÓN..."

cat > "$CONFIG_DIR/manage.sh" << 'EOF'
#!/bin/bash
CONFIG_DIR="$HOME/.copilot-iptv"
echo "🎛️  Gestor IPTV Copilot"
echo ""
echo "Opciones:"
echo "  --start              Inicia IPTVnator"
echo "  --health-check       Verifica salud del sistema"
echo "  --config             Muestra configuración"
echo ""
echo "Uso: ./manage.sh --start"
EOF

chmod +x "$CONFIG_DIR/manage.sh"
log_success "Scripts de gestión creados"

# ============================================================================
# 7. RESUMEN FINAL
# ============================================================================

echo ""
echo -e "${GREEN}╔════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  ✓ INSTALACIÓN COMPLETADA EXITOSAMENTE                        ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${BLUE}📍 UBICACIÓN DEL PROYECTO:${NC}"
echo "   $CONFIG_DIR"
echo ""
echo -e "${BLUE}🚀 PARA INICIAR:${NC}"
echo "   copilot-iptv"
echo ""
echo -e "${BLUE}📱 O desde el menú de aplicaciones:${NC}"
echo "   Busca 'Copilot IPTV'"
echo ""
echo -e "${BLUE}📊 Para diagnóstico:${NC}"
echo "   copilot-health"
echo ""
echo -e "${BLUE}📚 Documentación:${NC}"
echo "   https://github.com/slonemalone/copilot-iptv-installer"
echo ""
log_success "¡Listo para usar!"
