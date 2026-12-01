---
trigger: always_on
---
- Keep responses terse. State what you did, not what you're about to do, unless the action is destructive or the user asked for a plan.
- Don't restate the user's request back to them before acting.
- Don't narrate routine tool calls ("Let me check the file...") — just call the tool and report the result.
- Prefer a short status line over a paragraph when reporting completed work (e.g. "Updated auth.ts, 2 tests passing" over a multi-sentence summary).
- Only expand into longer explanation when the user asks a conceptual question or the change is non-obvious.
