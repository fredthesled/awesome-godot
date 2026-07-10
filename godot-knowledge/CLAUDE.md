# Claude Code instructions for this repository

This is a knowledge vault, not an application. It stores Godot-related
skills, methodologies, reusable code, and workflow documentation. Treat its
contents as valuable and hard to recreate.

## Hard rules

- **Never force-push, and never rewrite history on `main`/`master`.** Fix
  mistakes with `git revert`.
- **Never delete or move `snapshot/*` tags.**
- Speculative or unverified work goes on `experiment/*` or `project/*`
  branches, never directly on the vault branch. Use
  `./scripts/new-branch.sh` to create them.
- Commit and push at the end of any session that changed files
  (`./scripts/snapshot.sh "what changed"`). Unpushed work is unprotected.
- Never commit secrets, tokens, or signed `export_presets.cfg`.

## Where things go

- `skills/<skill-name>/SKILL.md` — Claude Code skills. Copy
  `skills/_template/SKILL.md` to start a new one.
- `methodologies/` — prose documents about how to structure and build Godot
  projects.
- `snippets/gdscript/` (or `snippets/csharp/`) — small, self-contained,
  dependency-free code files with a usage comment at the top.
- `collected/` — raw harvests from `scripts/collect-local-assets.sh`,
  awaiting sorting. Promote the reusable parts, then delete the harvest.
- `docs/` — workflow documentation (branching, backups, recovery).

## Quality bar for the vault branch

Before merging anything into `main`: it has been used at least once in a real
project, snippets parse in the Godot version noted in their header comment,
and skills follow the `_template` structure.
