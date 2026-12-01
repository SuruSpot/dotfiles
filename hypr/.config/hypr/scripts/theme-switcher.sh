#!/bin/bash
# ============================================================
# THEME SWITCHER — Omarchy Style
# Themes: emerald, sakura, ocean, amber
# Usage: ./theme-switcher.sh [theme-name]
# Without args: opens rofi picker
# ============================================================

THEME_DIR="$HOME/.config/themes"
HYPR_CONF="$HOME/.config/hypr/hyprland.conf"
WAYBAR_CSS="$HOME/.config/waybar/style.css"
WAYBAR_THEMES="$HOME/.config/waybar/themes"
ROFI_CONF="$HOME/.config/rofi/config.rasi"
SWAYNC_CSS="$HOME/.config/swaync/style.css"
CURRENT_THEME_FILE="$HOME/.config/themes/current"

mkdir -p "$THEME_DIR"

# ============================================================
# THEME DEFINITIONS
# accent | bg | waybar_accent | description | emoji
# ============================================================
declare -A EMERALD=([accent]="82E0AA" [accent_rgb]="130, 224, 170" [bg]="0e0e14" [name]="emerald" [label]="🌿 Emerald — Forest green")
declare -A SAKURA=( [accent]="F4A0B5" [accent_rgb]="244, 160, 181" [bg]="14060e" [name]="sakura"  [label]="🌸 Sakura — Cherry blossom")
declare -A OCEAN=(  [accent]="70B0E8" [accent_rgb]="112, 176, 232" [bg]="060e14" [name]="ocean"   [label]="🌊 Ocean — Deep blue")
declare -A AMBER=(  [accent]="E8C070" [accent_rgb]="232, 192, 112" [bg]="140e06" [name]="amber"   [label]="🌙 Amber — Warm golden")

apply_theme() {
    local THEME_NAME="$1"

    case "$THEME_NAME" in
        emerald) declare -n THEME=EMERALD ;;
        sakura)  declare -n THEME=SAKURA  ;;
        ocean)   declare -n THEME=OCEAN   ;;
        amber)   declare -n THEME=AMBER   ;;
        *)
            notify-send "Theme Switcher" "Unknown theme: $THEME_NAME" --icon=dialog-error
            exit 1
            ;;
    esac

    local ACCENT="${THEME[accent]}"
    local ACCENT_RGB="${THEME[accent_rgb]}"
    local BG="${THEME[bg]}"

    # 1. Update hyprland border color
    sed -i "s/col.active_border = rgb([0-9A-Fa-f]*)/col.active_border = rgb($ACCENT)/" "$HYPR_CONF"

    # 2. Swap waybar style if theme file exists, else patch CSS
    if [ -f "$WAYBAR_THEMES/$THEME_NAME.css" ]; then
        cp "$WAYBAR_THEMES/$THEME_NAME.css" "$WAYBAR_CSS"
    else
        # Patch the accent color in existing CSS
        sed -i "s/rgba([0-9]\+, [0-9]\+, [0-9]\+, 0\.2)/rgba($ACCENT_RGB, 0.2)/g" "$WAYBAR_CSS"
        sed -i "s/rgba([0-9]\+, [0-9]\+, [0-9]\+, 0\.1)/rgba($ACCENT_RGB, 0.1)/g" "$WAYBAR_CSS"
        sed -i "s/rgba([0-9]\+, [0-9]\+, [0-9]\+, 0\.08)/rgba($ACCENT_RGB, 0.08)/g" "$WAYBAR_CSS"
        sed -i "s/#[0-9A-Fa-f]\{6\} \+\/\* ACCENT \*\//#$ACCENT \/* ACCENT *\//g" "$WAYBAR_CSS"
        # Direct color replacement for known accent
        sed -i "s/color: #82E0AA;/color: #$ACCENT;/g; s/color: #F4A0B5;/color: #$ACCENT;/g; s/color: #70B0E8;/color: #$ACCENT;/g; s/color: #E8C070;/color: #$ACCENT;/g" "$WAYBAR_CSS"
        sed -i "s/border-color: #82E0AA;/border-color: #$ACCENT;/g; s/border-color: #F4A0B5;/border-color: #$ACCENT;/g; s/border-color: #70B0E8;/border-color: #$ACCENT;/g; s/border-color: #E8C070;/border-color: #$ACCENT;/g" "$WAYBAR_CSS"
        sed -i "s/border-bottom: 2px solid #82E0AA;/border-bottom: 2px solid #$ACCENT;/g; s/border-bottom: 2px solid #F4A0B5;/border-bottom: 2px solid #$ACCENT;/g; s/border-bottom: 2px solid #70B0E8;/border-bottom: 2px solid #$ACCENT;/g; s/border-bottom: 2px solid #E8C070;/border-bottom: 2px solid #$ACCENT;/g" "$WAYBAR_CSS"
    fi

    # 3. Update rofi accent
    sed -i "s/accent:     #[0-9A-Fa-f]\{6\};/accent:     #$ACCENT;/" "$ROFI_CONF"

    # 4. Update swaync if it exists
    if [ -f "$SWAYNC_CSS" ]; then
        sed -i "s/@define-color accent #[0-9A-Fa-f]\{6\};/@define-color accent #$ACCENT;/" "$SWAYNC_CSS"
        pkill -USR1 swaync 2>/dev/null || true
    fi

    # 5. Save current theme
    echo "$THEME_NAME" > "$CURRENT_THEME_FILE"

    # 6. Reload waybar & hyprland config
    pkill -USR2 waybar 2>/dev/null || (pkill waybar && sleep 0.5 && waybar &)
    hyprctl reload 2>/dev/null

    # 7. Notify
    notify-send "🎨 Theme Applied" "${THEME[label]}" --icon=preferences-desktop-theme -t 3000
}

# ============================================================
# MAIN — rofi picker or direct arg
# ============================================================

if [ -n "$1" ]; then
    apply_theme "$1"
else
    # Build rofi menu
    CURRENT=$(cat "$CURRENT_THEME_FILE" 2>/dev/null || echo "emerald")

    CHOICE=$(printf "🌿 Emerald — Forest green\n🌸 Sakura — Cherry blossom\n🌊 Ocean — Deep blue\n🌙 Amber — Warm golden" \
        | rofi -dmenu \
               -p "🎨 Theme: " \
               -selected-row 0 \
               -theme-str 'window { width: 400px; } listview { lines: 4; }')

    case "$CHOICE" in
        *"Emerald"*) apply_theme "emerald" ;;
        *"Sakura"*)  apply_theme "sakura"  ;;
        *"Ocean"*)   apply_theme "ocean"   ;;
        *"Amber"*)   apply_theme "amber"   ;;
    esac
fi
