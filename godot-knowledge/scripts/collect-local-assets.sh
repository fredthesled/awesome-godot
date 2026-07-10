#!/usr/bin/env bash
# Harvest Claude Code / Godot knowledge assets from the local machine into
# this repository, so they can be sorted into skills/, methodologies/, etc.
#
# Usage:
#   ./scripts/collect-local-assets.sh [PROJECTS_ROOT ...]
#
# PROJECTS_ROOT: one or more directories containing your Claude Code / Godot
# projects (default: ~/projects if it exists).
#
# This script only READS from the sources and copies into collected/.
# It never modifies your projects, so it is safe to run while Claude Code
# sessions (even hung ones) are open on those projects.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="$repo_root/collected/$(date +%Y-%m-%d)"
mkdir -p "$dest"

copied=0

copy_item() {
    # copy_item <source> <relative-dest-name>
    local src="$1" name="$2"
    if [ -e "$src" ]; then
        mkdir -p "$dest/$(dirname "$name")"
        cp -a "$src" "$dest/$name"
        echo "  + $name"
        copied=$((copied + 1))
    fi
}

echo "Collecting into $dest"

# --- User-level Claude Code assets ---------------------------------------
echo "User-level (~/.claude):"
copy_item "$HOME/.claude/skills"    "user/skills"
copy_item "$HOME/.claude/CLAUDE.md" "user/CLAUDE.md"
copy_item "$HOME/.claude/agents"    "user/agents"
copy_item "$HOME/.claude/commands"  "user/commands"

# --- Per-project assets ----------------------------------------------------
roots=("$@")
if [ ${#roots[@]} -eq 0 ] && [ -d "$HOME/projects" ]; then
    roots=("$HOME/projects")
fi

for root in "${roots[@]}"; do
    if [ ! -d "$root" ]; then
        echo "warning: $root is not a directory, skipping" >&2
        continue
    fi
    echo "Projects under $root:"
    # Find project markers: CLAUDE.md files, .claude dirs, project.godot files.
    # Depth-limited so a huge tree stays fast; skip .git and Godot caches.
    while IFS= read -r -d '' item; do
        rel="${item#"$root"/}"
        copy_item "$item" "projects/${rel//\//__}"
    done < <(find "$root" -maxdepth 4 \
                \( -name .git -o -name .godot -o -name node_modules \) -prune -o \
                \( -name 'CLAUDE.md' -o -name '.claude' -o -name '*.skill.md' \) \
                -print0 2>/dev/null)
done

echo
if [ "$copied" -eq 0 ]; then
    echo "Nothing found. Pass your projects directory explicitly:"
    echo "  ./scripts/collect-local-assets.sh ~/wherever/your/projects/are"
    exit 1
fi

echo "$copied item(s) collected."
echo "Next steps:"
echo "  1. Review $dest and move reusable items into skills/, methodologies/, snippets/."
echo "  2. Commit: ./scripts/snapshot.sh \"harvested local assets\""
