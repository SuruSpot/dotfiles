#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_HOME="${HOME}"
BACKUP_DIR="${TARGET_HOME}/.dotfiles-backup/$(date +%Y%m%d_%H%M%S)"
DRY_RUN=0
UNINSTALL=0
USE_STOW="auto"
INSTALL_PKGS=0

DEFAULT_PACKAGES=(
  shell
  terminal
  hypr
  quickshell
  rofi
  waybar
  desktop-utils
  theming
  emacs
  media
  tui
  scripts
  systemd
  agent
)

PACKAGES=()

usage() {
  cat <<'EOF'
Usage: ./install.sh [OPTIONS] [PACKAGE...]

Stow-compatible dotfiles installer with automatic backups.

Options:
  -n, --dry-run          Preview changes without modifying files
  -d, --uninstall        Remove symlinks pointing into this dotfiles repo
  -b, --backup-dir DIR   Override backup directory (default: ~/.dotfiles-backup/<timestamp>)
      --stow             Force using GNU stow (--no-folding)
      --no-stow          Force using built-in linker instead of GNU stow
      --install-pkgs     Install native & AUR packages from packages/pkglist-*.txt
  -h, --help             Show this help message

Default packages:
  shell terminal hypr quickshell rofi waybar desktop-utils theming
  emacs media tui scripts systemd agent
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--dry-run)
      DRY_RUN=1
      shift
      ;;
    -d|--uninstall)
      UNINSTALL=1
      shift
      ;;
    -b|--backup-dir)
      BACKUP_DIR="$2"
      shift 2
      ;;
    --stow)
      USE_STOW="yes"
      shift
      ;;
    --no-stow)
      USE_STOW="no"
      shift
      ;;
    --install-pkgs)
      INSTALL_PKGS=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      PACKAGES+=("$1")
      shift
      ;;
  esac
done

if [[ ${#PACKAGES[@]} -eq 0 ]]; then
  PACKAGES=("${DEFAULT_PACKAGES[@]}")
fi

log() {
  printf '%s\n' "$*"
}

run_cmd() {
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run]'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

backup_target() {
  local target="$1"
  local rel="${target#"${TARGET_HOME}/"}"
  local dest="${BACKUP_DIR}/${rel}"

  if [[ -L "$target" ]]; then
    local current_link
    current_link="$(readlink "$target")"
    # Already points inside this dotfiles repo; safe to replace without backing up
    if [[ "$current_link" == "${DOTFILES_DIR}/"* ]]; then
      return 0
    fi
  fi

  log "  backup: $target -> $dest"
  run_cmd mkdir -p "$(dirname "$dest")"
  if [[ -d "$target" && ! -L "$target" ]]; then
    run_cmd mv "$target" "$dest"
  else
    run_cmd cp -a "$target" "$dest"
  fi
}

atomic_symlink() {
  local src="$1"
  local target="$2"
  local tmp_link="${target}.dotfiles.tmp.$$"

  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run] ln -sfn %q %q\n' "$src" "$target"
  else
    ln -s "$src" "$tmp_link"
    mv -Tf "$tmp_link" "$target"
  fi
}

link_package_builtin() {
  local pkg="$1"
  local pkg_dir="${DOTFILES_DIR}/${pkg}"

  if [[ ! -d "$pkg_dir" ]]; then
    echo "Package not found: $pkg" >&2
    return 1
  fi

  log "Linking package: $pkg"
  while IFS= read -r -d '' dir; do
    local rel_dir="${dir#"${pkg_dir}"}"
    rel_dir="${rel_dir#/}"
    [[ -z "$rel_dir" ]] && continue
    local target_dir="${TARGET_HOME}/${rel_dir}"
    if [[ -e "$target_dir" && ! -d "$target_dir" ]] || [[ -L "$target_dir" && ! -d "$target_dir" ]]; then
      backup_target "$target_dir"
    fi
    if [[ ! -d "$target_dir" ]]; then
      run_cmd mkdir -p "$target_dir"
    fi
  done < <(find "$pkg_dir" -type d -print0)

  while IFS= read -r -d '' src; do
    local rel="${src#"${pkg_dir}/"}"
    local target="${TARGET_HOME}/${rel}"
    local parent
    parent="$(dirname "$target")"

    if [[ -L "$target" ]] && [[ "$(readlink "$target")" == "$src" ]]; then
      continue
    fi

    if [[ -e "$target" || -L "$target" ]]; then
      backup_target "$target"
    fi

    if [[ ! -d "$parent" ]]; then
      run_cmd mkdir -p "$parent"
    fi

    atomic_symlink "$src" "$target"
  done < <(find "$pkg_dir" \( -type f -o -type l \) -print0)
}

unlink_package_builtin() {
  local pkg="$1"
  local pkg_dir="${DOTFILES_DIR}/${pkg}"

  if [[ ! -d "$pkg_dir" ]]; then
    echo "Package not found: $pkg" >&2
    return 1
  fi

  log "Unlinking package: $pkg"
  while IFS= read -r -d '' src; do
    local rel="${src#"${pkg_dir}/"}"
    local target="${TARGET_HOME}/${rel}"

    if [[ -L "$target" ]] && [[ "$(readlink "$target")" == "$src" ]]; then
      run_cmd rm "$target"
    fi
  done < <(find "$pkg_dir" \( -type f -o -type l \) -print0)
}

prepare_conflicts_for_stow() {
  local pkg="$1"
  local pkg_dir="${DOTFILES_DIR}/${pkg}"

  while IFS= read -r -d '' src; do
    local rel="${src#"${pkg_dir}/"}"
    local target="${TARGET_HOME}/${rel}"

    if [[ -L "$target" ]] && [[ "$(readlink "$target")" == "$src" ]]; then
      continue
    fi
    if [[ -e "$target" || -L "$target" ]]; then
      backup_target "$target"
      if [[ -e "$target" || -L "$target" ]]; then
        run_cmd rm -rf "$target"
      fi
    fi
  done < <(find "$pkg_dir" \( -type f -o -type l \) -print0)
}

install_packages() {
  local native_list="${DOTFILES_DIR}/packages/pkglist-native.txt"
  local aur_list="${DOTFILES_DIR}/packages/pkglist-aur.txt"

  if [[ -f "$native_list" ]] && command -v pacman >/dev/null 2>&1; then
    log "Installing native packages from $native_list..."
    run_cmd sudo pacman -S --needed --noconfirm - < "$native_list"
  fi
  if [[ -f "$aur_list" ]] && command -v yay >/dev/null 2>&1; then
    log "Installing AUR packages from $aur_list..."
    run_cmd yay -S --needed --noconfirm - < "$aur_list"
  elif [[ -f "$aur_list" ]]; then
    log "Note: yay not found; install AUR packages manually from $aur_list"
  fi
}

if [[ $INSTALL_PKGS -eq 1 && $UNINSTALL -eq 0 ]]; then
  install_packages
fi

USE_STOW_BIN=0
if [[ "$USE_STOW" == "yes" ]]; then
  if ! command -v stow >/dev/null 2>&1; then
    echo "Error: GNU stow requested via --stow but not installed." >&2
    exit 1
  fi
  USE_STOW_BIN=1
elif [[ "$USE_STOW" == "auto" ]] && command -v stow >/dev/null 2>&1; then
  USE_STOW_BIN=1
fi

for pkg in "${PACKAGES[@]}"; do
  if [[ $UNINSTALL -eq 1 ]]; then
    if [[ $USE_STOW_BIN -eq 1 ]]; then
      log "Unstowing package: $pkg"
      if [[ $DRY_RUN -eq 1 ]]; then
        run_cmd stow -d "$DOTFILES_DIR" -t "$TARGET_HOME" -n -D "$pkg"
      else
        stow -d "$DOTFILES_DIR" -t "$TARGET_HOME" -D "$pkg"
      fi
    else
      unlink_package_builtin "$pkg"
    fi
  else
    if [[ $USE_STOW_BIN -eq 1 ]]; then
      log "Stowing package: $pkg"
      prepare_conflicts_for_stow "$pkg"
      if [[ $DRY_RUN -eq 1 ]]; then
        run_cmd stow --no-folding -d "$DOTFILES_DIR" -t "$TARGET_HOME" -n "$pkg"
      else
        stow --no-folding -d "$DOTFILES_DIR" -t "$TARGET_HOME" "$pkg"
      fi
    else
      link_package_builtin "$pkg"
    fi
  fi
done

if [[ $UNINSTALL -eq 0 ]]; then
  # Convenience symlinks for Scripts
  if [[ " ${PACKAGES[*]} " == *" scripts "* ]]; then
    run_cmd mkdir -p "${TARGET_HOME}/.local/bin"
    run_cmd ln -sfn "${TARGET_HOME}/Scripts/camera_import.py" "${TARGET_HOME}/.local/bin/camera-import"
    run_cmd ln -sfn "${TARGET_HOME}/Scripts/cleanup_and_mount.sh" "${TARGET_HOME}/cleanup_and_mount.sh"
  fi
fi

log "Done."
