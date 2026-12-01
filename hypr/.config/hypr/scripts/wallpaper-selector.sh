#!/usr/bin/env bash

# Directories
WALLPAPER_DIR="$HOME/Pictures/Wallpapers/default"
CACHE_DIR="$HOME/.cache/wallpaper-thumbs"
CURRENT_SYMLINK="$HOME/.config/current/background"

mkdir -p "$CACHE_DIR"
mkdir -p "$(dirname "$CURRENT_SYMLINK")"

# Rofi setup (adjusting columns and sizes for a grid)
ROFI_THEME=""
if [ -f "$HOME/.cache/wal/colors-rofi-dark.rasi" ]; then
    ROFI_THEME="-theme $HOME/.cache/wal/colors-rofi-dark.rasi"
fi
ROFI_CMD="rofi -dmenu -show-icons $ROFI_THEME -theme-str 'listview { columns: 4; lines: 3; } element-icon { size: 250px; } window { width: 1200px; }'"

# Build the list of images
declare -a IMAGES=()
while IFS= read -r -d $'\0'; do
    IMAGES+=("$REPLY")
done < <(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.webp" \) -print0)

# Generate thumbnails and build Rofi input
ROFI_INPUT=""
for img in "${IMAGES[@]}"; do
    basename_img=$(basename "$img")
    thumb_path="$CACHE_DIR/${basename_img}.thumb.jpg"

    # Create thumbnail if it doesn't exist or is older than the original image
    if [ ! -f "$thumb_path" ] || [ "$img" -nt "$thumb_path" ]; then
        # Create a 400x400 cropped thumbnail
        magick "$img" -thumbnail 400x400^ -gravity center -extent 400x400 "$thumb_path" 2>/dev/null || \
        convert "$img" -thumbnail 400x400^ -gravity center -extent 400x400 "$thumb_path" 2>/dev/null
    fi

    # Append to rofi input format: "Label\0icon\x1f/path/to/icon\n"
    ROFI_INPUT+="${basename_img}\0icon\x1f${thumb_path}\n"
done

# Show rofi and get selection
SELECTED=$(echo -en "$ROFI_INPUT" | eval "$ROFI_CMD" -p "🖼  Wallpapers ")

if [ -n "$SELECTED" ]; then
    FULL_PATH="$WALLPAPER_DIR/$SELECTED"

    # Set wallpaper with awww
    awww img "$FULL_PATH" --transition-type wipe --transition-angle 30 --transition-step 90 --transition-duration 1 --transition-fps 60

    # Symlink current wallpaper
    ln -sf "$FULL_PATH" "$CURRENT_SYMLINK"

    # Run Pywal
    if command -v wal &>/dev/null; then
        wal -i "$FULL_PATH" -n -s &
    fi

    notify-send "Wallpaper Applied" "$SELECTED" --icon="$CACHE_DIR/${SELECTED}.thumb.jpg" -t 2000
fi
