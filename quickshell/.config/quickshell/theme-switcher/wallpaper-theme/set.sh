#!/usr/bin/env bash
set -eu

img=${1:-}
[ -n "$img" ] || { echo "set.sh: usage: set.sh <image>" >&2; exit 1; }
[ -f "$img" ] || { echo "set.sh: no such image: $img" >&2; exit 1; }

dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
tool=${WALLPAPER_THEME_TOOL:-auto}

run_matugen() { matugen image "$img" -c "$dir/matugen/config.toml" -m dark --prefer saturation -q; }
run_wallust() { wallust run "$img" -d "$dir/wallust" -s -q; }

run_wal() {
    wal -q -i "$img"
    python3 -c "
import json, os
wal_path = os.path.expanduser('~/.cache/wal/colors.json')
out_path = os.path.expanduser('~/.config/quickshell/theme-switcher/wallpaper-theme.json')
if os.path.exists(wal_path):
    with open(wal_path) as f:
        w = json.load(f)
    bg = w['special']['background']
    fg = w['special']['foreground']
    c = w['colors']
    theme = {
        'name': 'Wallpaper',
        'family': 'Dynamic',
        'bgBase': bg,
        'bgSurface': c['color0'],
        'bgHover': c['color8'],
        'bgSelected': c['color1'],
        'bgBorder': c['color8'],
        'textPrimary': fg,
        'textSecondary': c['color7'],
        'textMuted': c['color8'],
        'accentPrimary': c['color4'],
        'accentCyan': c['color6'],
        'accentGreen': c['color2'],
        'accentOrange': c['color3'],
        'accentRed': c['color1']
    }
    with open(out_path, 'w') as f:
        json.dump(theme, f, indent=2)
"
}

case "$tool" in
  matugen) run_matugen ;;
  wallust) run_wallust ;;
  wal) run_wal ;;
  auto)
    if command -v matugen >/dev/null 2>&1; then run_matugen
    elif command -v wallust >/dev/null 2>&1; then run_wallust
    elif command -v wal >/dev/null 2>&1; then run_wal
    else echo "set.sh: need matugen, wallust, or wal installed" >&2; exit 1
    fi ;;
  *) echo "set.sh: unknown WALLPAPER_THEME_TOOL=$tool" >&2; exit 1 ;;
esac
python3 ~/.config/ChillPill-Shell/scripts/apply_pywal.py
