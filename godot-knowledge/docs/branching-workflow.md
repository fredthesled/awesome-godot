# Branching workflow

The purpose of this model is simple: make it impossible for a new project or
experiment to damage the material that already works.

## Branch roles

| Branch | Role | Rule |
|---|---|---|
| `main` | The vault. Verified skills, methodologies, snippets, docs. | Only merge things that have been used successfully at least once. Never force-push. |
| `project/<name>` | Long-lived branch for a specific game or tool built on this knowledge base. | Branch from `main`. Merge back only the *generalizable* parts (a new skill, an improved snippet), not project-specific content. |
| `experiment/<name>` | Short-lived branch for a risky idea or rewrite. | Branch from `main` or from a project branch. Delete freely when abandoned; merge when proven. |
| `snapshot/*` tags | Immutable known-good points. | Created by `scripts/snapshot.sh`. Never deleted or moved. |

## Day-to-day commands

Start a new project:

```bash
./scripts/new-branch.sh project my-roguelike
# equivalent to: git checkout -b project/my-roguelike main && git push -u origin project/my-roguelike
```

Try something risky:

```bash
./scripts/new-branch.sh experiment signal-bus-rewrite
```

Promote something that proved itself (from a project branch back to `main`):

```bash
git checkout main
git checkout -p project/my-roguelike -- skills/new-skill/   # cherry-pick just the reusable part
git commit -m "Promote new-skill from project/my-roguelike"
./scripts/snapshot.sh "promoted new-skill"
```

Prefer `git checkout <branch> -- <path>` or `git cherry-pick` over whole-branch
merges when promoting: project branches accumulate project-specific noise that
does not belong in the vault.

## Recovery

Because `main` is never force-pushed and snapshots are tagged, recovery is
always one of:

```bash
git tag -l 'snapshot/*'                  # find the last known-good point
git checkout -b recovery snapshot/2026-07-10-1430
```

or, if a local clone is corrupted, simply re-clone — the remote is the source
of truth:

```bash
git clone <remote-url> godot-knowledge-fresh
```

If you committed something to `main` by mistake, do not rewrite history;
revert it:

```bash
git revert <bad-commit>
```

## Working with Claude Code sessions

- Give each Claude Code project/session its own branch. If a session hangs or
  a container is lost, the branch on the remote still has everything that was
  pushed.
- End every meaningful working session with `./scripts/snapshot.sh` (or ask
  Claude to commit and push before you step away). Unpushed work is the only
  work that can be lost.
