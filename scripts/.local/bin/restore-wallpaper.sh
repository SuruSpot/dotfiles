#!/usr/bin/env bash
# Start awww daemon
awww-daemon &
sleep 1 # Wait for daemon to initialize

# Get quickshell wallpaper
WP="$(cat "$HOME/.config/quickshell/wallpaper.conf" 2>/dev/null)"

if [ -n "$WP" ] && [ -f "$WP" ]; then
    awww img "$WP" --transition-type none
else
    # Fallback
    awww img "$HOME/Pictures/Wallpapers/default/desktop.jpg" --transition-type none
fi
