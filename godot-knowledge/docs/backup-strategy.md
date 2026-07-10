# Backup strategy

Three layers, cheapest first. The goal is that no single failure — a hung
CLI session, a corrupted working directory, a lost laptop — can destroy
working material.

## Layer 1: push early, push often

Anything committed *and pushed* survives the loss of the local machine or a
remote container. The `scripts/snapshot.sh` helper makes this a single
command:

```bash
./scripts/snapshot.sh "short description of what works now"
```

It commits everything, creates a `snapshot/YYYY-MM-DD-HHMM` tag, and pushes
branch + tags.

Habits that make this layer work:

- Snapshot **before** starting anything risky, not just after finishing.
- Snapshot before letting any tool (including Claude Code) do a large
  refactor or file reorganization.
- Treat "it works" as a trigger: the moment something works, snapshot it.

## Layer 2: offline bundles

A git remote can also be lost (account issues, accidental deletion, force
push by a misbehaving tool). `git bundle` produces a single file containing
the entire repository — every branch, tag, and commit — that can be stored
anywhere (external drive, cloud storage):

```bash
./scripts/snapshot.sh --bundle          # also writes ../godot-knowledge-YYYY-MM-DD.bundle
```

Restore from a bundle:

```bash
git clone godot-knowledge-2026-07-10.bundle restored-repo
```

Keep the last few bundles; a monthly cadence is enough since layer 1 covers
day-to-day loss.

## Layer 3: harvesting from live projects

Skills and conventions evolve *inside* projects. The knowledge base only
protects what gets copied back into it. Periodically (and especially before
deleting or resetting any project directory), run on the machine that hosts
your projects:

```bash
./scripts/collect-local-assets.sh ~/projects
```

This gathers into `collected/` (which is committed like everything else):

- `~/.claude/skills/` — user-level Claude Code skills
- `~/.claude/CLAUDE.md` — global instructions
- every `CLAUDE.md`, `.claude/` directory, and `*.skill.md` under the given
  projects root

Then sort the harvest: promote genuinely reusable items into `skills/`,
`methodologies/`, or `snippets/`, and delete the rest of `collected/` once
sorted. The script never modifies the source projects — it only copies — so
it is safe to run against projects whose Claude Code sessions are currently
hung or unresponsive.

## What is deliberately NOT backed up here

- Godot binary assets and full game projects — those belong in their own
  repositories (with Git LFS if needed). This repo stores *knowledge*:
  skills, docs, and small self-contained code.
- Secrets, tokens, `export_presets.cfg` with signing credentials. The
  `.gitignore` blocks the common offenders; keep it that way.
