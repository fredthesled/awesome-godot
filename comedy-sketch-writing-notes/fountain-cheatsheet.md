# Fountain Cheat Sheet (for Sketch Writing)

Fountain is a plain-text screenplay format: `.fountain` files, human-readable,
version-control friendly, free forever. You type simple rules; the tooling
(e.g. the **Better Fountain** VS Code extension) renders correct, consistent
formatting and exports PDF. This fixes the "keep the format consistent" problem
because the format is enforced by convention + tooling, not by hand.

## Recommended setup

- **Editor:** VS Code + the **Better Fountain** extension (free; syntax
  highlighting, character autocomplete, live preview, PDF export). VS Code has
  git built in.
- **AI help ("contextual formatting"):** GitHub Copilot (free tier) or Cursor —
  autocompletes character cues, keeps dialogue blocks consistent, converts rough
  text into proper Fountain on request. (Claude Code works too.)
- **In-browser:** put the repo on GitHub, open a **Codespace** = full VS Code in
  the browser with the same extension + Copilot.
- **Students/teachers:** may get Copilot Pro free via GitHub Education.

## The syntax you actually need for sketches

| Element | How you write it |
| --- | --- |
| Scene heading | A line starting with `INT.` or `EXT.` — e.g. `INT. COFFEE SHOP - DAY` |
| Character cue | A line in ALL CAPS (the character's name) |
| Dialogue | The line(s) directly under a character cue |
| Parenthetical | `(beat)` / `(tearing up)` on its own line under the cue |
| Action / stage direction | Plain text (not all caps, no leading INT./EXT.) |
| Emphasis | `*italics*`, `**bold**`, `_underline_` |
| Transition | Right-aligned, e.g. `CUT TO:` (a line ending in `TO:`) |
| Title page | `Title:` / `Author:` / `Draft date:` as key-value lines at the very top |

That's ~90% of it. Notes:

- A **character cue** is just an ALL-CAPS line; the plain lines beneath it are that
  character's dialogue until a blank line.
- Use `(CONT'D)` after a name if the same character speaks again after an action
  line — most tools add it automatically.
- To force a line to be treated as action even if it's all caps, start it with `!`.
  To force a character cue, start it with `@` (useful for lowercase names).
- No page-break fiddling, no margins to set — the renderer handles all of it.

## Workflow

1. Create a repo (e.g. `sketches/`), add `.fountain` files — one per sketch.
2. Write using the rules above; watch the live preview to confirm it's formatting
   correctly.
3. Commit each draft — you get full version history and clean diffs.
4. Export to PDF when you need to hand something in or perform it.
5. WriterDuet exports to Fountain/FDX, so anything started there can move here.
