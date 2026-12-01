#!/bin/bash
# Bluetooth Panel — Minimal

BT_ON=$(bluetoothctl show 2>/dev/null | awk '/Powered/{print $2}')
CONNECTED=$(bluetoothctl devices Connected 2>/dev/null | head -1 | cut -d' ' -f3-)

if [ "$BT_ON" != "yes" ]; then
    CHOICE=$(printf "  Turn On\n" | rofi -dmenu \
        -theme ~/.cache/wal/colors-rofi-dark.rasi \
        -theme-str "window { width: 280px; } listview { lines: 2; }" \
        -mesg "󰂲  Bluetooth Off" -no-custom -p "")
    [ "$CHOICE" = "  Turn On" ] && bluetoothctl power on
    exit
fi

PAIRED=$(bluetoothctl devices Paired 2>/dev/null | while read -r _ mac name; do
    st=$(bluetoothctl info "$mac" 2>/dev/null | awk '/Connected/{print $2}')
    [ "$st" = "yes" ] && echo "  󰂱  $name" || echo "  󰂳  $name"
done)

MENU=$(echo "$PAIRED"
printf "\n"
printf "  Scan for Devices\n"
printf "  Turn Off\n"
printf "  Open bluetoothctl\n")

HEADER="󰂱  ${CONNECTED:-No device connected}"

CHOICE=$(echo "$MENU" | rofi -dmenu \
    -theme ~/.cache/wal/colors-rofi-dark.rasi \
    -theme-str "window { width: 300px; } listview { lines: 10; }" \
    -mesg "$HEADER" -no-custom -p "")

case "$CHOICE" in
    *"Scan"*)
        notify-send "Bluetooth" "Scanning 10s..." -t 2000
        bluetoothctl scan on & sleep 10; bluetoothctl scan off ;;
    *"Turn Off"*)
        bluetoothctl power off ;;
    *"bluetoothctl"*)
        kitty -e bluetoothctl & ;;
    *"󰂱"*)
        name=$(echo "$CHOICE" | sed 's/.*󰂱  //')
        mac=$(bluetoothctl devices Paired | grep "$name" | awk '{print $2}')
        bluetoothctl disconnect "$mac" ;;
    *"󰂳"*)
        name=$(echo "$CHOICE" | sed 's/.*󰂳  //')
        mac=$(bluetoothctl devices Paired | grep "$name" | awk '{print $2}')
        bluetoothctl connect "$mac" ;;
esac
