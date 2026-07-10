---
name: godot-project-setup
description: Use when creating a new Godot project or bringing an existing one under version control. Sets up the canonical directory layout, .gitignore, editor settings, and git hygiene for a Godot 4.x project.
---

# Godot project setup

## When to use

- "Start a new Godot project", "set up the repo for my game"
- An existing Godot project has no `.gitignore` or commits `.godot/`

## Instructions

1. Create the project structure:

   ```
   project.godot
   scenes/          # one directory per scene "domain": scenes/player/, scenes/ui/
   scripts/         # only for scripts NOT attached to a single scene (autoloads, resources)
   assets/          # art, audio, fonts — subdivided by type: assets/sprites/, assets/sfx/
   addons/          # third-party plugins (committed, so builds are reproducible)
   tests/           # GUT or gdUnit4 tests if the project has them
   ```

   Scripts that belong to one scene live *next to that scene file*
   (`scenes/player/player.tscn` + `scenes/player/player.gd`), not in a
   global scripts/ directory.

2. Write `.gitignore` before the first commit:

   ```gitignore
   .godot/
   *.translation
   export_presets.cfg
   *.pck
   .DS_Store
   ```

   Note: in Godot 4, `.godot/` replaces the old `.import/` cache. Do commit
   `*.import` metadata files next to assets — they are needed for
   deterministic imports.

3. Pin the Godot version. Record it in the README and in
   `project.godot` (`config/features`). Everyone (and every CI job) uses that
   exact version.

4. If any binary assets exceed ~10 MB, set up Git LFS *before* committing
   them: `git lfs track "*.png" "*.wav" "*.glb"` as appropriate.

5. First commit = empty project that opens cleanly in the editor. Tag it
   `snapshot/project-init` so there is always a known-good root.

## Pitfalls

- Committing `.godot/` — it is a per-machine cache and causes constant
  conflicts. If it slipped in: `git rm -r --cached .godot && commit`.
- Ignoring `*.import` files — other clones will re-import with default
  settings and silently lose import tweaks.
- `export_presets.cfg` may contain signing credentials; keep it ignored and
  document required presets in the README instead.
