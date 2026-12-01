#!/bin/bash
# All-In-One Menu — Omarchy Inspired

# Options
apps="󰀻  Applications"
wifi="󰖩  Network"
bt="󰂯  Bluetooth"
audio="󰕾  Audio Settings"
sys="󰻠  System Monitor"
power="⏻  Power Menu"

options="$apps\n$wifi\n$bt\n$audio\n$sys\n$power"

CHOICE=$(echo -e "$options" | rofi -dmenu \
    -theme ~/.cache/wal/colors-rofi-dark.rasi \
    -theme-str '
        window { width: 320px; border-radius: 12px; border: 1px; border-color: @color2; }
        listview { lines: 6; padding: 10px; }
        element { padding: 12px; border-radius: 8px; }
        element-text { font: "JetBrainsMono Nerd Font 13"; }
        inputbar { enabled: false; }
    ' \
    -p "" -mesg "  System Hub")

case "$CHOICE" in
    "$apps")
        rofi -show drun -theme ~/.cache/wal/colors-rofi-dark.rasi -theme-str 'window { width: 600px; border-radius: 12px; border: 1px; border-color: @color2; }'
        ;;
    "$wifi")
        ~/.config/hypr/scripts/wifi-panel.sh
        ;;
    "$bt")
        ~/.config/hypr/scripts/bluetooth-panel.sh
        ;;
    "$audio")
        ~/.config/hypr/scripts/volume-panel.sh
        ;;
    "$sys")
        ~/.config/hypr/scripts/system-panel.sh
        ;;
    "$power")
        ~/.config/hypr/scripts/power-menu.sh
        ;;
esac
