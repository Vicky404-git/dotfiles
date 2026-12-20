#!/bin/bash

# =========================================
# Vicky-404 Universal Installer
# Supports:
# - Debian / Ubuntu
# - Gentoo
# - macOS (Apple Silicon / Intel)
# =========================================

set -e

# Resolve repo path dynamically (works even when overriding $HOME for testing)
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ---------- Colors ----------
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# ---------- Helper: Backup & Symlink ----------
link_config() {
  local src="$1"
  local dest="$2"
  local name="$3"

  if [ ! -e "$src" ]; then
    echo -e "${YELLOW}⚠ Skipped (missing in repo):${NC} $name"
    return
  fi

  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    rm -rf "${dest}.bak"
    mv "$dest" "${dest}.bak"
    echo -e "${YELLOW}Backed up:${NC} $name -> ${name}.bak"
  fi

  rm -rf "$dest"
  ln -s "$src" "$dest"
  echo -e "${GREEN}✔ Linked:${NC} $name"
}

# ---------- Detect OS / Distro ----------
OS="${1:-$(uname -s)}"

if [ "$OS" = "Darwin" ]; then
  DISTRO="macos"
elif [ -f /etc/gentoo-release ]; then
  DISTRO="gentoo"
elif [ -f /etc/debian_version ]; then
  DISTRO="debian"
else
  DISTRO="unknown"
fi

# ---------- Banner ----------
clear

echo -e "${BLUE}===========================================${NC}"
echo -e "${GREEN}      Vicky-404 Universal Installer        ${NC}"
echo -e "${BLUE}===========================================${NC}"
echo -e "${YELLOW}Detected OS/Distro:${NC} $DISTRO"

if [ "$DISTRO" = "unknown" ]; then
  echo -e "${RED}[!] Unsupported OS/distro${NC}"
  exit 1
fi

# =========================================
# macOS BRANCH
# =========================================
if [ "$DISTRO" = "macos" ]; then
  echo -e "\n${BLUE}[*] Setting up macOS environment...${NC}"

  if command -v brew &>/dev/null; then
    if [ -f "$DOTFILES_DIR/macos/Brewfile" ]; then
      echo -e "${BLUE}[*] Installing packages from Brewfile...${NC}"
      brew bundle --file="$DOTFILES_DIR/macos/Brewfile"
    else
      echo -e "${YELLOW}[!] macos/Brewfile not found, skipping brew bundle.${NC}"
    fi
  else
    echo -e "${YELLOW}[!] Homebrew not found — skipping brew bundle (install at https://brew.sh).${NC}"
  fi

  echo -e "\n${BLUE}[*] Linking macOS configs...${NC}"
  mkdir -p "$HOME/.config"

  mac_shared=("kitty" "nvim" "btop" "fastfetch" "yazi" "wallpapers")
  for config in "${mac_shared[@]}"; do
    link_config "$DOTFILES_DIR/$config" "$HOME/.config/$config" "$config"
  done

  mac_only=("yabai" "skhd")
  for config in "${mac_only[@]}"; do
    link_config "$DOTFILES_DIR/macos/$config" "$HOME/.config/$config" "macos/$config"
  done

  link_config "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc" ".zshrc"

  echo -e "\n${GREEN}===========================================${NC}"
  echo -e "${GREEN}     macOS Installation Complete 🚀        ${NC}"
  echo -e "${GREEN}===========================================${NC}"
  exit 0
fi

# =========================================
# LINUX BRANCH
# =========================================
SUDO=""
if [ "$EUID" -ne 0 ]; then
  SUDO="sudo"
fi

echo
echo "Choose your environment:"
echo "1) i3 (X11 - Stable, Lightweight)"
echo "2) Hyprland (Wayland - Modern)"
echo

read -p "Enter choice (1 or 2): " wm_choice

install_debian_core() {
  echo -e "\n${BLUE}[*] Updating system...${NC}"
  $SUDO apt update -y
  $SUDO apt upgrade -y

  echo -e "\n${BLUE}[*] Installing core packages...${NC}"
  $SUDO apt install -y \
    git curl wget vim neovim kitty zsh tmux htop btop fastfetch \
    rofi dunst yazi playerctl brightnessctl network-manager \
    network-manager-gnome bluez blueman pipewire wireplumber \
    feh unzip flameshot picom

  echo -e "\n${BLUE}[*] Enabling services...${NC}"
  $SUDO systemctl enable --now NetworkManager
  $SUDO systemctl enable --now bluetooth
}

install_gentoo_core() {
  echo -e "\n${BLUE}[*] Syncing Portage...${NC}"
  emerge --sync

  echo -e "\n${BLUE}[*] Installing core packages...${NC}"
  emerge \
    app-editors/neovim app-editors/vim app-shells/zsh app-shells/tmux \
    app-admin/htop sys-process/btop x11-terms/kitty x11-misc/rofi \
    x11-misc/dunst media-gfx/feh app-misc/fastfetch net-misc/networkmanager \
    net-wireless/blueman media-video/pipewire media-video/wireplumber \
    app-misc/yazi media-gfx/flameshot x11-misc/picom dev-vcs/git \
    net-misc/curl net-misc/wget

  echo -e "\n${BLUE}[*] Enabling services...${NC}"
  rc-update add NetworkManager default
  rc-update add bluetooth default
  rc-service NetworkManager start
  rc-service bluetooth start
}

if [ "$DISTRO" = "debian" ]; then
  install_debian_core
elif [ "$DISTRO" = "gentoo" ]; then
  install_gentoo_core
fi

if [ "$wm_choice" = "1" ]; then
  echo -e "\n${BLUE}[*] Installing i3 setup...${NC}"
  [ "$DISTRO" = "debian" ] && $SUDO apt install -y i3 polybar
  [ "$DISTRO" = "gentoo" ] && emerge x11-wm/i3 x11-misc/polybar
  WM_DIR="i3"
elif [ "$wm_choice" = "2" ]; then
  echo -e "\n${BLUE}[*] Installing Hyprland setup...${NC}"
  [ "$DISTRO" = "debian" ] && $SUDO apt install -y hyprland waybar swaybg
  [ "$DISTRO" = "gentoo" ] && emerge gui-wm/hyprland gui-apps/waybar gui-apps/swaybg
  WM_DIR="hypr"
else
  echo -e "${RED}[!] Invalid choice${NC}"
  exit 1
fi

echo -e "\n${BLUE}[*] Linking Linux configs...${NC}"
mkdir -p "$HOME/.config"

configs=(
  "kitty"
  "nvim"
  "btop"
  "rofi"
  "dunst"
  "fastfetch"
  "yazi"
  "wallpapers"
  "$WM_DIR"
)

[ "$wm_choice" = "1" ] && configs+=("polybar" "picom")
[ "$wm_choice" = "2" ] && configs+=("waybar")

for config in "${configs[@]}"; do
  link_config "$DOTFILES_DIR/$config" "$HOME/.config/$config" "$config"
done

link_config "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc" ".zshrc"

echo -e "\n${BLUE}[*] Setting zsh as default shell...${NC}"
chsh -s "$(which zsh)"

echo
echo -e "${GREEN}===========================================${NC}"
echo -e "${GREEN}         Installation Complete 🚀          ${NC}"
echo -e "${GREEN}===========================================${NC}"
echo
echo -e "${YELLOW}Next Steps:${NC}"
echo "1. Reboot system"
echo "2. Login into i3/Hyprland"
echo "3. Run: fastfetch"
echo "4. Enjoy the setup"
echo
