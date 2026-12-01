#!/bin/bash
# WiFi Panel — Minimal

IFACE=$(nmcli -t -f DEVICE,TYPE dev | grep ":wifi" | cut -d: -f1 | head -1)
IFACE=${IFACE:-wlan0}

SSID=$(nmcli -t -f active,ssid dev wifi | grep "^yes:" | cut -d: -f2)
SIGNAL=$(nmcli -t -f active,signal dev wifi | grep "^yes:" | cut -d: -f2)
IP=$(nmcli dev show "$IFACE" 2>/dev/null | awk '/IP4.ADDRESS\[1\]/{split($2,a,"/"); print a[1]}')
GATEWAY=$(nmcli dev show "$IFACE" 2>/dev/null | awk '/IP4.GATEWAY/{print $2}')
PING=$(ping -c 1 -W 1 8.8.8.8 2>/dev/null | awk -F'time=' '/time=/{printf "%.0f ms",$2+0}')
PING=${PING:-"—"}

if [ -z "$SSID" ]; then
    HEADER="󰖪  Not Connected"
else
    HEADER="   ${SSID}"
fi

# Nearby networks
NETWORKS=$(nmcli -t -f ssid,signal dev wifi list 2>/dev/null \
    | awk -F: '!seen[$1]++ && $1 != "" {
        s=$2+0
        bar=(s>=75)?"▰▰▰▰":(s>=50)?"▰▰▰▱":(s>=25)?"▰▰▱▱":"▰▱▱▱"
        printf "  %s  %s  %d%%\n", $1, bar, s
    }' | head -8)

MENU=$(printf "  IP       %s\n" "${IP:-—}"
printf "  Gateway  %s\n" "${GATEWAY:-—}"
printf "  Signal   %s%%\n" "${SIGNAL:-0}"
printf "  Ping     %s\n" "$PING"
printf "\n"
printf "  Disconnect\n"
printf "  Network Manager\n"
printf "\n"
echo "$NETWORKS")

CHOICE=$(echo "$MENU" | rofi -dmenu \
    -theme ~/.cache/wal/colors-rofi-dark.rasi \
    -theme-str "window { width: 340px; } listview { lines: 14; } message > textbox { content: \"$HEADER\"; }" \
    -mesg "$HEADER" \
    -no-custom -p "")

case "$CHOICE" in
    *"Disconnect"*)
        nmcli dev disconnect "$IFACE"
        notify-send "WiFi" "Disconnected" -t 2000 ;;
    *"Network Manager"*)
        kitty -e nmtui & ;;
    "  "*)
        NET=$(echo "$CHOICE" | sed 's/^  //' | awk '{print $1}')
        [ -n "$NET" ] && [ "$NET" != "$SSID" ] && \
            (nmcli dev wifi connect "$NET" 2>/dev/null || kitty -e nmtui &) ;;
esac
