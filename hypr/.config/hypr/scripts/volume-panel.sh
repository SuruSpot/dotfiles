#!/bin/bash
# Volume Panel — Minimal

VOL=$(pamixer --get-volume 2>/dev/null || echo 0)
pamixer --get-mute &>/dev/null && MUTED=true || MUTED=false

[ "$MUTED" = true ] && ICON="󰝟  Muted" || {
    [ "$VOL" -ge 70 ] && ICON="󰕾  ${VOL}%" || \
    [ "$VOL" -ge 30 ] && ICON="󰖀  ${VOL}%" || \
    ICON="󰕿  ${VOL}%"
}

SINK=$(pactl get-default-sink 2>/dev/null | sed 's/.*\.\(.*\)/\1/' | cut -c1-28)

MENU=$(printf "  Mute / Unmute\n"
printf "  ───\n"
printf "  100%%\n"
printf "   75%%\n"
printf "   50%%\n"
printf "   25%%\n"
printf "   10%%\n"
printf "  ───\n"
printf "  +5%%\n"
printf "  −5%%\n"
printf "  ───\n"
printf "  Audio Settings\n")

CHOICE=$(echo "$MENU" | rofi -dmenu \
    -theme ~/.cache/wal/colors-rofi-dark.rasi \
    -theme-str "window { width: 280px; } listview { lines: 11; }" \
    -mesg "$ICON" \
    -no-custom -p "")

case "$CHOICE" in
    *"Mute"*)          pamixer -t ;;
    *"100%"*)          pamixer --set-volume 100 ;;
    *"75%"*)           pamixer --set-volume 75 ;;
    *"50%"*)           pamixer --set-volume 50 ;;
    *"25%"*)           pamixer --set-volume 25 ;;
    *"10%"*)           pamixer --set-volume 10 ;;
    *"+5%"*)           pamixer -i 5 ;;
    *"−5%"*)           pamixer -d 5 ;;
    *"Audio Settings"*) pavucontrol & ;;
esac
