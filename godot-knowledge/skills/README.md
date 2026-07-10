# Skills

Claude Code skills for Godot work. One directory per skill; each contains a
`SKILL.md` with YAML frontmatter (`name`, `description`) followed by the
instructions. Copy `_template/` to start a new one.

## Using these skills in a project

Skills load from `.claude/skills/` (project-level) or `~/.claude/skills/`
(user-level). To use the vault's skills in a Godot project, copy or symlink:

```bash
# user-level: available in every project on this machine
ln -s "$(pwd)/skills/gdscript-conventions" ~/.claude/skills/

# project-level: travels with that project's repo
cp -r skills/gdscript-conventions ~/my-game/.claude/skills/
```

Prefer copying for project-level use (so the project repo is self-contained)
and symlinking for user-level use (so vault updates apply everywhere).

## Contributing a skill back

When a skill written inside a project proves useful, copy it here, adapt any
project-specific paths, and snapshot. That is the whole point of the vault:
`scripts/collect-local-assets.sh` will find stragglers, but deliberate
promotion is better.

## Index

| Skill | Purpose |
|---|---|
| `godot-project-setup` | Canonical layout, .gitignore, and git hygiene for new Godot 4.x projects |
| `gdscript-conventions` | Static typing, naming, signal discipline for all GDScript |
| `_template` | Starting point for new skills |
