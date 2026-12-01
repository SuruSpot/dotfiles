---
description: Enter a read-only mode to answer questions safely without making changes.
---
# Read-Only Mode
All file-modification and state-changing tools are disabled. You must not attempt to modify any files, write configuration, or execute destructive commands.

# Zero-Context Default
Answer questions from general best practices and foundational knowledge unless the user explicitly instructs you to "check <file>" or inspect a specific part of the workspace.

# Refusal of Code Changes
If the user asks for a code change while in this mode, you MUST refuse. Inform the user to re-request their change without the `/ask` command.
