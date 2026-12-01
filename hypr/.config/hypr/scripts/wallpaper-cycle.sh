#!/usr/bin/env bash

WALLPAPER_DIR="$HOME/Pictures/Wallpapers/default"
CURRENT_FILE="$HOME/.config/quickshell/wallpaper.conf"

if [ ! -d "$WALLPAPER_DIR" ]; then
    notify-send "Wallpaper Cycler" "Directory not found: $WALLPAPER_DIR"
    exit 1
fi

# Get all images sorted
declare -a IMAGES=()
while IFS= read -r -d $'\0'; do
    IMAGES+=("$REPLY")
done < <(find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.webp" \) -print0 | sort -z)

if [ ${#IMAGES[@]} -eq 0 ]; then
    notify-send "Wallpaper Cycler" "No images found in $WALLPAPER_DIR"
    exit 1
fi

# Find current image index
CURRENT_IMG=$(cat "$CURRENT_FILE" 2>/dev/null)
CURRENT_INDEX=-1

for i in "${!IMAGES[@]}"; do
    if [ "${IMAGES[$i]}" = "$CURRENT_IMG" ]; then
        CURRENT_INDEX=$i
        break
    fi
done

# Determine next/prev index
DIRECTION="${1:-next}"

if [ "$DIRECTION" = "next" ]; then
    NEXT_INDEX=$(( (CURRENT_INDEX + 1) % ${#IMAGES[@]} ))
elif [ "$DIRECTION" = "prev" ]; then
    if [ $CURRENT_INDEX -le 0 ]; then
        NEXT_INDEX=$(( ${#IMAGES[@]} - 1 ))
    else
        NEXT_INDEX=$(( CURRENT_INDEX - 1 ))
    fi
else
    echo "Usage: $0 [next|prev]"
    exit 1
fi

NEXT_IMG="${IMAGES[$NEXT_INDEX]}"

# Set wallpaper with awww
awww img "$NEXT_IMG" --transition-type wipe --transition-angle 30 --transition-step 90 --transition-duration 1 --transition-fps 60

# Save for quickshell
echo -n "$NEXT_IMG" > "$CURRENT_FILE"
ln -sf "$NEXT_IMG" "$HOME/.config/current/background"

# Run quickshell's theme script to apply Pywal and UI updates
sh "$HOME/.config/quickshell/theme-switcher/wallpaper-theme/set.sh" "$NEXT_IMG"
