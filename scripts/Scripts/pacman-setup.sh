#!/bin/bash
set -e

echo "=== Step 1: Demoting all packages to --asdeps ==="
pacman -Qqe | sudo pacman -D --asdeps -
echo "Step 1 done."

echo ""
echo "=== Step 2: Promoting master list to --asexplicit ==="
sudo pacman -D --asexplicit \
  base \
  linux \
  linux-firmware \
  intel-ucode \
  efibootmgr \
  networkmanager \
  sudo \
  nano \
  git \
  ntfs-3g \
  unzip \
  usbutils \
  tree \
  rtl8821ce-dkms-git \
  sof-firmware \
  brightnessctl \
  network-manager-applet \
  ffmpegthumbnailer \
  wf-recorder \
  wlr-randr \
  nwg-displays \
  hyprland \
  kitty \
  waybar \
  rofi \
  mako \
  swaylock \
  hyprsunset \
  swaybg \
  ttf-jetbrains-mono \
  woff2-font-awesome \
  python-pywal \
  zram-generator \
  yazi \
  localsend-bin \
  yay \
  btop \
  fastfetch \
  udiskie \
  hyprshot \
  pamixer \
  pavucontrol \
  tty-clock \
  antigravity \
  cava \
  firefox \
  thorium-browser-bin \
  spotify \
  spicetify-cli \
  obsidian \
  syncthing \
  audiorelay \
  jellyfin \
  sonarr \
  prowlarr \
  qbittorrent
echo "Step 2 done."

echo ""
echo "=== Step 3: Orphan list preview ==="
echo "Packages marked for removal:"
pacman -Qdtq
echo ""
echo "Review the list above carefully before running:"
echo "  sudo pacman -Rns \$(pacman -Qdtq)"
