#!/bin/bash
# verify-structure.sh - Verify that files referenced in agent configs exist on disk.

echo "=== Verifying Agent Configurations ==="

CONFIG_FILES="AGENTS.md GEMINI.md .agent/rules/*.md .agent/workflows/*.md"

# Use grep to find things that look like paths (e.g. .agent/something or *.md or *.sh)
# This is a rudimentary check. We specifically look for paths ending in .md or .sh or starting with .agent
MISSING=0

for config in $CONFIG_FILES; do
    if [ -f "$config" ]; then
        echo "Checking references in: $config"
        # Extract matches that look like file paths
        # We'll match anything that starts with a . or / or alphanumeric, and contains / and ends in an extension or slash
        PATHS=$(grep -oE '\b(\.agent/|./)?[a-zA-Z0-9_\-\.]+/+[a-zA-Z0-9_\-\./]+\.(md|sh)\b' "$config" | sort | uniq)
        
        for p in $PATHS; do
            # Strip leading ./ if present
            CLEAN_PATH="${p#./}"
            if [ ! -e "$CLEAN_PATH" ]; then
                echo "  [WARNING] Broken reference found: $CLEAN_PATH"
                MISSING=1
            fi
        done
    fi
done

if [ $MISSING -eq 0 ]; then
    echo "All referenced paths in agent configs exist on disk."
else
    echo "Some paths were missing!"
    exit 1
fi
