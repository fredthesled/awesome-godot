# Godot Knowledge Base

A version-controlled home for everything Godot-related that must not be lost:
Claude Code skills, methodologies, reusable code, and the workflow rules that
let you branch off new projects and experiments without risking the parts
that already work.

## Why this exists

Working knowledge (skills, conventions, snippets, project templates) was
previously scattered across individual Claude Code project directories. When
a session hangs or a project directory gets corrupted, anything that lives
only there is at risk. This repository is the durable copy: everything in it
is committed, pushed, and tagged, so any project or experiment can be rebuilt
from a known-good state.

## Layout

| Path | Contents |
|---|---|
| `skills/` | Claude Code skills (one directory per skill, each with a `SKILL.md`) |
| `methodologies/` | How-we-build-things documents (scene architecture, signal discipline, …) |
| `snippets/` | Reusable, self-contained GDScript / C# code |
| `docs/` | Workflow docs: branching model, backup strategy, recovery, troubleshooting |
| `scripts/` | Automation: harvest assets from local projects, snapshot, branch helpers |
| `CLAUDE.md` | Standing instructions for Claude Code sessions working in this repo |

## Quick start

1. **Harvest what you already have.** On the machine where your Claude Code
   projects live (including the currently unresponsive ones — their files on
   disk are intact even if the CLI session is hung), run:

   ```bash
   ./scripts/collect-local-assets.sh ~/path/to/projects-root
   ```

   This copies `~/.claude/skills`, global and per-project `CLAUDE.md` files,
   and per-project `.claude/` directories into `collected/`, ready to be
   sorted into `skills/` and `methodologies/`.

2. **Snapshot whenever something works.**

   ```bash
   ./scripts/snapshot.sh "state-machine skill verified"
   ```

   Commits, tags (`snapshot/YYYY-MM-DD-HHMM`), and pushes in one step.

3. **Branch for anything speculative.** `main` only ever contains verified,
   working material. New ideas go on `project/<name>` or `experiment/<name>`
   branches — see [`docs/branching-workflow.md`](docs/branching-workflow.md).

## The one rule

**`main` is the vault.** Nothing lands on `main` until it has been used
successfully at least once. Everything else — drafts, half-finished skills,
risky refactors — lives on a branch, where it can fail without consequence.
