# Dotfiles

Personal Arch Linux + Hyprland dotfiles organized as GNU Stow-compatible packages.

## Packages

| Package | Contents |
|---|---|
| `shell` | `.zshrc`, `.p10k.zsh`, `.bashrc`, `.bash_profile`, `.profile`, `.zshenv`, `.gitconfig` |
| `terminal` | `kitty/kitty.conf`, `foot/foot.ini` |
| `hypr` | `hypr/` (`hyprland.lua`, `hypridle.conf`, `hyprlock.conf`, `hyprpaper.conf`, `monitors.lua`, `windowrules.lua`, `workspaces.lua`, `scripts/`), `environment.d/`, `autostart/`, `nwg-displays/`, `flameshot/`, browser/Electron Wayland flags, `mimeapps.list` |
| `quickshell` | Customized `quickshell/`, `chillpill-shell/config.jsonc`, and `ChillPill-Shell/` (source/QML/scripts; `build/` and compiled `.so` libraries excluded) |
| `rofi` | `rofi/` themes, launchers, powermenus, applets, scripts, and images |
| `waybar` | `waybar/config`, `waybar/style.css` |
| `desktop-utils` | `swaync/`, `swaylock/`, `wlogout/`, `mako/` |
| `theming` | `.gtkrc-2.0`, `gtk-3.0/`, `gtk-4.0/`, `fontconfig/`, `wal/`, `spicetify/` |
| `emacs` | `.doom.d/` (`config.el`, `init.el`, `packages.el`) |
| `media` | `mpv/`, `zathura/`, `cava/`, `ytsurf/config`, `ytkew/config.toml` & `themes/`, `watui/config.yaml` |
| `tui` | `btop/`, `bottom/` |
| `scripts` | `Scripts/` utilities and text scripts in `.local/bin/` |
| `systemd` | User units in `systemd/user/` (`camera-importer.service`, `waybar.service`) |
| `agent` | `AGENTS.md`, `GEMINI.md`, `.agent/` rules, workflows, and skills |

## Installation

Preview first:
```bash
./install.sh --dry-run
```

Link all packages (automatically backs up conflicting existing files to `~/.dotfiles-backup/<timestamp>`):
```bash
./install.sh
```

Link specific packages only (or use GNU `stow --no-folding` directly):
```bash
./install.sh shell terminal hypr
```

Restore Arch Linux packages (optional):
```bash
./install.sh --install-pkgs
# or manually:
sudo pacman -S --needed - < packages/pkglist-native.txt
yay -S --needed - < packages/pkglist-aur.txt
```

## Notes & Excluded Local State

- **Excluded secrets/state**: `ytkew/cookie.txt`, `ytkew/state.toml`, `ytsurf/sub.json`, `aichat/config.yaml`, `opencode/*.json`, `rclone/`, shell histories, and backup files (`*.bak`, `*.bkp`, `*.save*`) are intentionally omitted.
- **Runtime-generated files kept local**: `quickshell/theme.conf`, `quickshell/wallpaper.conf`, `quickshell/monitor-manager.conf`, `quickshell/theme-switcher/wallpaper-theme.json`, `hypr/theme-borders.lua`, and `kitty/theme-colors.conf` are excluded and `.gitignore`d so theme/wallpaper switches do not dirty the repository.
- **ChillPill-Shell C++ backend**: Compiled `.so` files and `build/` are excluded. On a fresh machine, rebuild via `cmake -B build && cmake --build build` inside `~/.config/ChillPill-Shell`.
- **Non-expanded home paths**: If deploying under a username other than `suryansh`, update the user path in `desktop-utils/.config/wlogout/style.css` (GTK CSS `@import`), `theming/.config/gtk-3.0/bookmarks`, `theming/.config/spicetify/config-xpui.ini`, and `scripts/Scripts/99-sdcard-health.rules`.
