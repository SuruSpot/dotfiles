#!/bin/bash

if [ -z "$1" ]; then
    echo "Usage: $0 /path/to/image.jpg"
    exit 1
fi

WP=$1

# Apply wallpaper with swaybg
killall swaybg 2>/dev/null
swaybg -i "$WP" -m fill & disown

# Generate colors with pywal (this automatically recreates colors-waybar.css and colors-rofi-dark.rasi)
wal -i "$WP" -n

# Reload Hyprland borders
hyprctl reload

# Reload Waybar
systemctl --user restart waybar.service

# Send notification
notify-send "Theme Updated" "Colors extracted from wallpaper"
