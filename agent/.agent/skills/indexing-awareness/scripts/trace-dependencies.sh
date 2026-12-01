#!/bin/bash
# trace-dependencies.sh - Grep for file dependencies or symbol usages.

if [ -z "$1" ]; then
    echo "Usage: $0 <file_path_or_symbol>"
    exit 1
fi

TARGET="$1"
DIR="${2:-.}"

if [ -f "$TARGET" ]; then
    echo "=== Tracing File: $TARGET ==="
    
    echo "-> Forward Dependencies (Imports/Requires inside $TARGET):"
    grep -E '^(import|require|include|use |from )' "$TARGET" || echo "  (None found)"
    
    echo ""
    echo "<- Reverse Dependencies (Files importing $TARGET):"
    BASENAME=$(basename "$TARGET")
    NAME_NO_EXT="${BASENAME%.*}"
    
    # Exclude common ignores to speed up search
    grep -rnI -E "(import|require|include|use |from ).*($BASENAME|$NAME_NO_EXT)" "$DIR" \
        --exclude-dir=node_modules \
        --exclude-dir=.git \
        --exclude-dir=dist \
        --exclude-dir=build \
        --exclude-dir=.gemini \
        --exclude-dir=".git" --exclude-dir=".cache" --exclude-dir=".cargo" --exclude-dir=".local" --exclude-dir=".rustup" --exclude-dir=".var" --exclude-dir=".config"

else
    echo "=== Tracing Symbol: $TARGET ==="
    
    echo "-> Usages and Definitions in repository:"
    grep -rnI -w "$TARGET" "$DIR" \
        --exclude-dir=node_modules \
        --exclude-dir=.git \
        --exclude-dir=dist \
        --exclude-dir=build \
        --exclude-dir=.gemini \
        --exclude-dir=".git" --exclude-dir=".cache" --exclude-dir=".cargo" --exclude-dir=".local" --exclude-dir=".rustup" --exclude-dir=".var" --exclude-dir=".config"
fi
