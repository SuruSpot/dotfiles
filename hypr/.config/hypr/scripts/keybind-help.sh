#!/bin/bash
# ============================================================
# KEYBIND HELP — Shows keybind cheatsheet via rofi
# SUPER + / to open
# ============================================================

rofi -dmenu -no-custom \
     -p "⌨  Keybinds" \
     -theme-str 'window { width: 620px; } listview { lines: 20; }' \
     -mesg "Press Esc to close" << 'EOF'
━━━━━━━━━━━━━━━━━  CORE ACTIONS  ━━━━━━━━━━━━━━━━━
SUPER + Space       → App Launcher (rofi)
SUPER + T           → Terminal (kitty)
SUPER + B           → Browser (firefox)
SUPER + E           → File Manager (yazi)
SUPER + Q           → Close Window
SUPER + F           → Fullscreen
SUPER + V           → Toggle Float
━━━━━━━━━━━━━━━━━  FOCUS & MOVE  ━━━━━━━━━━━━━━━━━
SUPER + H/K         → Focus Left / Up
SUPER + Arrows      → Focus (any direction)
SUPER SHIFT + Arrows / HJKL → Swap Window
SUPER ALT + Arrows  → Resize Window
━━━━━━━━━━━━━━━━━  WORKSPACES  ━━━━━━━━━━━━━━━━━━━
SUPER + 1-0         → Switch to workspace 1-10
SUPER SHIFT + 1-0   → Move window to workspace
━━━━━━━━━━━━━━━━━  SYSTEM PANELS  ━━━━━━━━━━━━━━━━
SUPER CTRL + A      → Audio (pavucontrol)
SUPER CTRL + B      → Bluetooth (bluetoothctl)
SUPER CTRL + W      → Wi-Fi (nmtui)
SUPER CTRL + T      → System Monitor (btop)
SUPER CTRL + L      → Lock Screen
━━━━━━━━━━━━━━━━━  EXTRAS  ━━━━━━━━━━━━━━━━━━━━━━━
SUPER + X           → Power Menu
SUPER + P           → Theme Picker
SUPER + N           → Notifications
SUPER + W           → Wallpaper Picker
SUPER + /           → This Help
SUPER + F8 / CTRL+N → Night Light Toggle
━━━━━━━━━━━━━━━━━  SCREENSHOTS  ━━━━━━━━━━━━━━━━━━
SUPER SHIFT + S     → Screenshot region (clipboard)
SUPER + Print       → Screenshot region (file)
Print               → Screenshot full screen
━━━━━━━━━━━━━━━━━  MEDIA  ━━━━━━━━━━━━━━━━━━━━━━━━
XF86AudioRaise/Lower → Volume up/down
XF86AudioMute       → Mute
Brightness Up/Down  → Screen brightness
SUPER ALT + R       → Screen recorder toggle
EOF
