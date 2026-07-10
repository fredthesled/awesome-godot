#!/usr/bin/env bash
# Commit everything, tag it as a known-good snapshot, and push.
#
# Usage:
#   ./scripts/snapshot.sh "message describing what works"
#   ./scripts/snapshot.sh --bundle "message"    # also write an offline .bundle backup
#
# Snapshot tags are immutable recovery points: snapshot/YYYY-MM-DD-HHMM

set -euo pipefail

# Anchor to the git repo root so this works both when godot-knowledge is
# its own repository and when it is embedded in a host repository.
repo_root="$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)"
cd "$repo_root"

bundle=false
if [ "${1:-}" = "--bundle" ]; then
    bundle=true
    shift
fi
msg="${1:-snapshot}"

stamp="$(date +%Y-%m-%d-%H%M)"
tag="snapshot/$stamp"
branch="$(git rev-parse --abbrev-ref HEAD)"

git add -A
if git diff --cached --quiet; then
    echo "Nothing new to commit; tagging current HEAD."
else
    git commit -m "Snapshot: $msg"
fi

if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
    echo "Tag $tag already exists; skipping tag."
else
    git tag -a "$tag" -m "$msg"
fi

if git remote get-url origin >/dev/null 2>&1; then
    git push -u origin "$branch" --follow-tags
    echo "Pushed $branch and tags to origin."
else
    echo "No 'origin' remote configured — snapshot is local only." >&2
fi

if $bundle; then
    bundle_file="../$(basename "$repo_root")-$stamp.bundle"
    git bundle create "$bundle_file" --all
    echo "Offline backup written: $bundle_file"
    echo "Verify anytime with: git bundle verify $bundle_file"
fi

echo "Snapshot complete: $tag ($msg)"
