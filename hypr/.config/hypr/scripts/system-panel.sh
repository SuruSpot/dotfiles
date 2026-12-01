#!/bin/bash
# System Panel — Minimal

CPU=$(top -bn1 | awk '/Cpu/{print int($2)}' 2>/dev/null || echo 0)
MEM_USED=$(free -m | awk '/^Mem/{print $3}')
MEM_TOTAL=$(free -m | awk '/^Mem/{print $2}')
MEM_PCT=$(( MEM_USED * 100 / MEM_TOTAL ))
DISK_PCT=$(df / | awk 'NR==2{print $5}' | tr -d %)
BAT=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1)
BAT_ST=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1)
TEMP=$(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1 | awk '{printf "%.0f°C",$1/1000}')
UPTIME=$(uptime -p | sed 's/up //')

[ "$BAT_ST" = "Charging" ] && BAT_ICON="󰂄" || BAT_ICON="󰁹"

MENU=$(printf "  Uptime     %s\n" "$UPTIME"
printf "  Temp       %s\n" "${TEMP:-—}"
printf "\n"
printf "  CPU        %s%%\n" "$CPU"
printf "  RAM        %s%%   %sMB / %sMB\n" "$MEM_PCT" "$MEM_USED" "$MEM_TOTAL"
printf "  Disk       %s%%\n" "${DISK_PCT:-—}"
[ -n "$BAT" ] && printf "  Battery    %s  %s%%  %s\n" "$BAT_ICON" "$BAT" "${BAT_ST:-—}"
printf "\n"
printf "  Open btop\n")

CHOICE=$(echo "$MENU" | rofi -dmenu \
    -theme ~/.cache/wal/colors-rofi-dark.rasi \
    -theme-str "window { width: 380px; } listview { lines: 10; }" \
    -mesg "  System" \
    -no-custom -p "")

[ "$CHOICE" = "  Open btop" ] && kitty -e btop &
