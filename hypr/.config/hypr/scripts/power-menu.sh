#!/bin/bash
# Power Menu — Minimal

CHOICE=$(printf "  Lock\n  Logout\n󰒲  Suspend\n  Reboot\n  Shutdown" \
    | rofi -dmenu \
        -theme ~/.cache/wal/colors-rofi-dark.rasi \
        -theme-str "window { width: 240px; } listview { lines: 5; }" \
        -mesg "  Session" \
        -no-custom -p "")

case "$CHOICE" in
    *"Lock"*)     swaylock ;;
    *"Logout"*)   hyprctl dispatch exit ;;
    *"Suspend"*)  systemctl suspend ;;
    *"Reboot"*)   systemctl reboot ;;
    *"Shutdown"*) systemctl poweroff ;;
esac
