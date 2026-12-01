#!/bin/bash
# index-structure.sh - Prints directory tree, file counts by extension, and approx file sizes.

set -e

DIR="${1:-.}"

echo "=== Directory Tree ==="
# Print directory tree up to depth 3, ignoring common hidden or bulky directories.
tree -L 3 -I "node_modules|.git|dist|build|venv|.gemini|.cache|.cargo|.rustup|.local" "$DIR"

echo ""
echo "=== File Counts by Extension ==="
find "$DIR" -maxdepth 3 -type f \
  -not -path '*/\.*' \
  -not -path '*/node_modules/*' \
  -not -path '*/dist/*' \
  -not -path '*/build/*' \
  -not -path '*/venv/*' \
  | awk -F. '{
      if (NF>1 && $NF ~ /^[a-zA-Z0-9]+$/) {
          ext=$NF
      } else {
          ext="no_extension"
      }
      count[ext]++
  } END {
      for (ext in count) {
          printf "%-15s %d\n", ext, count[ext]
      }
  }' | sort -nr -k2

echo ""
echo "=== Approximate File Sizes by Extension ==="
find "$DIR" -maxdepth 3 -type f \
  -not -path '*/\.*' \
  -not -path '*/node_modules/*' \
  -not -path '*/dist/*' \
  -not -path '*/build/*' \
  -not -path '*/venv/*' \
  -exec du -b {} + \
  | awk -F. '{
      size=$1
      sub(/^[0-9]+[ \t]+/, "", $0) # remove size and tab to get filename
      if (NF>1 && $NF ~ /^[a-zA-Z0-9]+$/) {
          ext=$NF
      } else {
          ext="no_extension"
      }
      total_size[ext] += size
  } END {
      for (ext in total_size) {
          bytes = total_size[ext]
          if (bytes > 1024*1024*1024) {
              printf "%-15s %.2f GB\n", ext, bytes/(1024*1024*1024)
          } else if (bytes > 1024*1024) {
              printf "%-15s %.2f MB\n", ext, bytes/(1024*1024)
          } else if (bytes > 1024) {
              printf "%-15s %.2f KB\n", ext, bytes/1024
          } else {
              printf "%-15s %d B\n", ext, bytes
          }
      }
  }' | sort -nr -k2
