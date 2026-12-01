#!/bin/bash
# ============================================================
# WALLPAPER SWITCHER — Omarchy Style
# Opens rofi file picker → applies wallpaper → optionally pywal
# ============================================================

WALLPAPER_DIR="$HOME/Pictures/Wallpapers"
CURRENT_WALLPAPER_FILE="$HOME/.config/themes/current-wallpaper"

mkdir -p "$WALLPAPER_DIR"
mkdir -p "$(dirname "$CURRENT_WALLPAPER_FILE")"

# Use rofi to select from wallpaper folder
SELECTED=$(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.webp" \) \
    -exec basename {} \; | sort | \
    rofi -dmenu \
         -p "🖼  Wallpaper: " \
         -theme-str 'window { width: 400px; } listview { lines: 10; }')

if [ -n "$SELECTED" ]; then
    FULL_PATH="$WALLPAPER_DIR/$SELECTED"

    # Apply wallpaper
    pkill swaybg 2>/dev/null
    swaybg -i "$FULL_PATH" -m fill &

    # Save it as current
    echo "$FULL_PATH" > "$CURRENT_WALLPAPER_FILE"

    # Run pywal if available (generates color palette, optional)
    if command -v wal &>/dev/null; then
        wal -i "$FULL_PATH" -n -s &   # -n = no set wallpaper (swaybg handles it), -s = skip screen
    fi

    notify-send "🖼 Wallpaper" "Applied: $SELECTED" --icon=image-x-generic -t 2000
fi
