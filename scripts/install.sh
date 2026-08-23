#!/usr/bin/env bash
# =============================================================================
# geoduck dotfiles — install.sh
# Works on: Debian/Ubuntu (WSL), macOS
# Uses GNU Stow to symlink packages into $HOME
# =============================================================================
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OS="$(uname -s)"

# --- Colours for output ------------------------------------------------------
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'
info() { echo -e "${GREEN}==>${NC} $*"; }
warn() { echo -e "${YELLOW}  !${NC} $*"; }
section() { echo -e "\n${GREEN}--- $* ---${NC}"; }

# --- Detect package manager --------------------------------------------------
install_pkg() {
  if [[ "$OS" == "Darwin" ]]; then
    brew install "$@" 2>/dev/null || warn "brew install $* failed — install manually"
  else
    sudo apt-get install -y "$@" 2>/dev/null || warn "apt install $* failed — install manually"
  fi
}

# --- Install stow if missing -------------------------------------------------
section "Checking dependencies"
if ! command -v stow &>/dev/null; then
  info "Installing stow..."
  install_pkg stow
fi

# --- Install tools if missing ------------------------------------------------
section "Installing tools"

if ! command -v starship &>/dev/null; then
  info "Installing starship..."
  curl -sS https://starship.rs/install.sh | sh -s -- --yes
fi

if ! command -v eza &>/dev/null; then
  info "Installing eza..."
  if [[ "$OS" == "Darwin" ]]; then
    brew install eza
  else
    EZA_VER=$(curl -s https://api.github.com/repos/eza-community/eza/releases/latest |
      grep '"tag_name"' | cut -d'"' -f4)
    curl -Lo /tmp/eza.tar.gz \
      "https://github.com/eza-community/eza/releases/download/${EZA_VER}/eza_x86_64-unknown-linux-gnu.tar.gz"
    tar -xf /tmp/eza.tar.gz -C /tmp
    sudo mv /tmp/eza /usr/local/bin/eza
    rm /tmp/eza.tar.gz
  fi
fi

if ! command -v bat &>/dev/null && ! command -v batcat &>/dev/null; then
  info "Installing bat..."
  install_pkg bat
fi

# bat is named 'batcat' on Debian/Ubuntu — add symlink
if command -v batcat &>/dev/null && ! command -v bat &>/dev/null; then
  mkdir -p "$HOME/.local/bin"
  ln -sf /usr/bin/batcat "$HOME/.local/bin/bat"
  info "bat symlink created at ~/.local/bin/bat"
fi

# Install bat Catppuccin Frappe theme
if command -v bat &>/dev/null || command -v batcat &>/dev/null; then
  BAT_THEMES="$(bat --config-dir 2>/dev/null || batcat --config-dir 2>/dev/null)/themes"
  if [ ! -f "$BAT_THEMES/Catppuccin Frappe.tmTheme" ]; then
    info "Installing bat Catppuccin Frappé theme..."
    mkdir -p "$BAT_THEMES"
    curl -Lo "$BAT_THEMES/Catppuccin Frappe.tmTheme" \
      "https://raw.githubusercontent.com/catppuccin/bat/main/themes/Catppuccin%20Frappe.tmTheme"
    bat cache --build 2>/dev/null || batcat cache --build 2>/dev/null || true
  fi
fi

if ! command -v fzf &>/dev/null; then
  info "Installing fzf..."
  install_pkg fzf
fi

# --- ble.sh (Linux/WSL only) -------------------------------------------------
if [[ "$OS" != "Darwin" ]]; then
  if [ ! -d "$HOME/.local/share/blesh" ]; then
    info "Installing ble.sh..."
    BLE_VER=$(curl -s https://api.github.com/repos/akinomyoga/ble.sh/releases/latest |
      grep '"tag_name"' | cut -d'"' -f4)
    curl -Lo /tmp/ble.sh.tar.gz \
      "https://github.com/akinomyoga/ble.sh/releases/download/${BLE_VER}/ble-${BLE_VER#v}.tar.gz"
    tar -xf /tmp/ble.sh.tar.gz -C /tmp
    make -C "/tmp/ble-${BLE_VER#v}" install PREFIX="$HOME/.local"
    rm -rf /tmp/ble.sh.tar.gz "/tmp/ble-${BLE_VER#v}"
  fi
fi

# --- Stow packages -----------------------------------------------------------
section "Stowing dotfiles"

PACKAGES=(bash git starship gh lazygit nvim tmux neomutt tmuxp)

for pkg in "${PACKAGES[@]}"; do
  if [ -d "$DOTFILES_DIR/$pkg" ]; then
    info "Stowing $pkg..."
    # --restow removes then re-creates symlinks (handles updates cleanly)
    stow --restow --target="$HOME" --dir="$DOTFILES_DIR" "$pkg" &&
      echo "  ✓ $pkg" ||
      warn "$pkg had conflicts — resolve manually then re-run"
  else
    warn "Package '$pkg' not found in $DOTFILES_DIR — skipping"
  fi
done

# --- Done --------------------------------------------------------------------
section "Done"
echo ""
echo "  Reload your shell:  source ~/.bashrc"
echo "  Or start a new terminal session."
echo ""
echo "  If you see □ boxes in the prompt, set your terminal font to MesloLGS NF"
echo "  Windows Terminal:   Ctrl+,  →  Profiles → Defaults → Font face"

# --- tmux plugin manager (TPM) -----------------------------------------------
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
  info "Installing TPM (tmux plugin manager)..."
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
fi
