#!/usr/bin/env bash
# Toggle On-Screen Virtual Keyboard (squeekboard / wvkbd / maliit)

if pgrep -x "squeekboard" > /dev/null; then
    pkill -x "squeekboard"
elif pgrep -f "wvkbd" > /dev/null; then
    pkill -f "wvkbd"
elif pgrep -f "maliit-keyboard" > /dev/null; then
    pkill -f "maliit-keyboard"
else
    if command -v squeekboard > /dev/null 2>&1; then
        squeekboard &
    elif command -v wvkbd-mobintl > /dev/null 2>&1; then
        wvkbd-mobintl -L 300 &
    elif command -v wvkbd > /dev/null 2>&1; then
        wvkbd -L 300 &
    elif command -v maliit-keyboard > /dev/null 2>&1; then
        maliit-keyboard &
    else
        notify-send "On-Screen Keyboard" "No OSK detected. You can install squeekboard:\n  sudo pacman -S squeekboard" -i input-keyboard
    fi
fi
