import json
import os
import colorsys

def adjust_color(hex_color, lightness_offset):
    hex_color = hex_color.lstrip('#')
    r, g, b = tuple(int(hex_color[i:i+2], 16) for i in (0, 2, 4))
    h, l, s = colorsys.rgb_to_hls(r/255.0, g/255.0, b/255.0)
    l = max(0, min(1, l + lightness_offset))
    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return f"#{int(r*255):02x}{int(g*255):02x}{int(b*255):02x}"

wal_path = os.path.expanduser("~/.cache/wal/colors.json")
with open(wal_path, "r") as f:
    data = json.load(f)

bg = data["special"]["background"]
fg = data["special"]["foreground"]
accent = data["colors"]["color4"]

theme_path = os.path.expanduser("~/.config/ChillPill-Shell/qml/Theme.qml")
with open(theme_path, "r") as f:
    theme_data = f.read()

import re
def replace_prop(prop, val):
    global theme_data
    theme_data = re.sub(rf'(property string {prop}: )".*?"', rf'\1"{val}"', theme_data)

replace_prop("bg", bg)
replace_prop("bg1", adjust_color(bg, 0.02))
replace_prop("bg2", adjust_color(bg, 0.04))
replace_prop("bg3", adjust_color(bg, 0.06))
replace_prop("bg4", adjust_color(bg, 0.08))
replace_prop("bg5", adjust_color(bg, 0.12))
replace_prop("bg6", adjust_color(bg, 0.15))
replace_prop("bg7", adjust_color(bg, 0.18))
replace_prop("bg8", adjust_color(bg, 0.22))
replace_prop("bg9", adjust_color(bg, 0.26))

replace_prop("bgD", adjust_color(bg, -0.02))
replace_prop("bgD1", adjust_color(bg, -0.04))

replace_prop("fg", fg)
replace_prop("fg1", adjust_color(fg, 0.05))
replace_prop("fg2", adjust_color(fg, -0.05))
replace_prop("fg3", adjust_color(fg, -0.15))
replace_prop("fg4", adjust_color(fg, -0.25))

replace_prop("sliderBg", adjust_color(fg, -0.2))
replace_prop("accent", accent)

with open(theme_path, "w") as f:
    f.write(theme_data)

