#!/usr/bin/env bash
# Extract the godot-knowledge/ directory out of its host repository into a
# brand-new standalone git repository (history included), and optionally
# point it at a new GitHub remote.
#
# Run this from the HOST repo (e.g. awesome-godot) on the branch containing
# godot-knowledge/:
#
#   ./godot-knowledge/scripts/extract-standalone.sh ~/godot-knowledge
#   cd ~/godot-knowledge
#   # create an empty repo on GitHub named godot-knowledge, then:
#   git remote add origin git@github.com:<you>/godot-knowledge.git
#   git push -u origin main --follow-tags

set -euo pipefail

target="${1:-}"
if [ -z "$target" ]; then
    echo "usage: $0 <destination-directory>" >&2
    exit 1
fi
if [ -e "$target" ]; then
    echo "error: $target already exists — refusing to overwrite" >&2
    exit 1
fi

host_root="$(git rev-parse --show-toplevel)"
if [ ! -d "$host_root/godot-knowledge" ]; then
    echo "error: no godot-knowledge/ directory at $host_root" >&2
    exit 1
fi

# git subtree split rewrites history so the new repo contains only the
# commits that touched godot-knowledge/, with paths re-rooted.
cd "$host_root"
split_ref="$(git subtree split --prefix=godot-knowledge HEAD)"

git init -b main "$target"
cd "$target"
git fetch "$host_root" "$split_ref"
git reset --hard FETCH_HEAD

echo
echo "Standalone repository created at $target"
echo "Next: create an empty GitHub repo, then inside $target run:"
echo "  git remote add origin git@github.com:<you>/godot-knowledge.git"
echo "  git push -u origin main"
