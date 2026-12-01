---
trigger: always_on
---
# Indexing Codebase
- **Index before act**: Run the `.agent/skills/indexing-awareness/scripts/index-structure.sh` script at the start of any new task instead of assuming directory structure.
- **Grep, don't guess**: Never reference a function, type, or module without first verifying it exists via `grep -rnI` or the `.agent/skills/indexing-awareness/scripts/trace-dependencies.sh` script.
- **Verify after change**: After renaming, deleting, or moving files, always grep for lingering references to the old name or path to prevent broken imports.
