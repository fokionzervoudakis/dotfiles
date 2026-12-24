#!/usr/bin/env bash
# Show all uncommitted changes, staged or not, optionally for the given paths
# only; with "staged", only the staged changes.
# Usage: diff.sh [staged | <path>...]
set -euo pipefail

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not inside a git repo: run $0 by absolute path from the repo, not from the skill's directory"; exit 1; }
cd "$(git rev-parse --show-toplevel)" # git prints paths from the root

if [[ ${1:-} == staged ]]; then
  git diff --cached
else
  base=HEAD
  if ! git rev-parse -q --verify HEAD >/dev/null; then
    base=$(git hash-object -t tree /dev/null) # no commits yet: diff against an empty tree
  fi
  git diff "$base" -- "$@"
fi
