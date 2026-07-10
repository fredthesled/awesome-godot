#!/usr/bin/env bash
# Start a new project or experiment branch from the vault (main), after
# making sure the current state is snapshotted so nothing can be lost.
#
# Usage:
#   ./scripts/new-branch.sh project my-roguelike
#   ./scripts/new-branch.sh experiment signal-bus-rewrite

set -euo pipefail

scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$scripts_dir" rev-parse --show-toplevel)"
cd "$repo_root"

kind="${1:-}"
name="${2:-}"
if [[ "$kind" != "project" && "$kind" != "experiment" ]] || [ -z "$name" ]; then
    echo "usage: $0 {project|experiment} <name>" >&2
    exit 1
fi

branch="$kind/$name"

if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "Uncommitted changes detected — snapshotting first."
    "$scripts_dir/snapshot.sh" "auto-snapshot before creating $branch"
fi

base="main"
git rev-parse -q --verify "$base" >/dev/null || base="master"

git checkout -b "$branch" "$base"
if git remote get-url origin >/dev/null 2>&1; then
    git push -u origin "$branch"
fi

echo "On $branch (from $base). Fail freely — the vault is untouched."
