#!/usr/bin/env bash
set -e

echo "[1/2] Emptying desktop Trash to reclaim Linux partition space..."
TRASH_DIR="$HOME/.local/share/Trash"
if [ -d "$TRASH_DIR" ]; then
  rm -rf "$TRASH_DIR"/files/* "$TRASH_DIR"/info/* "$TRASH_DIR"/expunged/* 2>/dev/null || true
  echo "Trash emptied successfully."
else
  echo "Trash folder not found; nothing to empty."
fi

echo "[2/2] Checking and mounting /mnt/SV..."
if mountpoint -q /mnt/SV; then
  echo "/mnt/SV is already mounted."
else
  echo "Mounting /mnt/SV (sudo required)..."
  sudo mount /mnt/SV
  echo "/mnt/SV mounted successfully."
fi

echo ""
echo "=== Disk Status ==="
df -h / /mnt/SV
