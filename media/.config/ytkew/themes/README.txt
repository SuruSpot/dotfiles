Drop a .toml file in this directory and it becomes a theme. The file name is
the theme name, so `ayu.toml` gives you a theme called `ayu`, selectable from
the options pane (esc -> options -> theme).

A theme is three colours:

    dark   = "#3d4751"   # borders and inactive chrome
    mid    = "#b3b1ad"   # secondary text
    bright = "#ffcc66"   # accents, titles, the progress bar

Both `#rrggbb` and `rrggbb` are accepted. Add `name = "..."` to use a name
other than the file name.

Reusing a built-in name (gruvbox, nord, dracula, catppuccin, tokyonight,
everforest, rosepine, solarized, matrix, mono) replaces that theme, so you can
retune a shipped one without patching ytkew.

`cover` is reserved: it means "take the colours from the album art".

Themes are read at startup, so restart ytkew after adding one. A file that
does not parse is reported on startup and skipped -- the rest still load.
