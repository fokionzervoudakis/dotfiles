#!/usr/bin/env bash
# Stage everything (unless "staged") and scan it for secrets. Exit 1 if
# betterleaks is missing or finds one, putting back what was staged before.
# Usage: scan.sh [staged]
set -euo pipefail

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not inside a git repo: run $0 by absolute path from the repo, not from the skill's directory"; exit 1; }

if ! command -v betterleaks >/dev/null; then
  echo "betterleaks is not installed"
  exit 1
fi

staged_before=$(git write-tree) # an id for what is staged now
if [[ ${1:-} != staged ]]; then
  git add -A
fi

if ! betterleaks git --pre-commit --staged --no-banner; then
  git read-tree "$staged_before"
  exit 1
fi
