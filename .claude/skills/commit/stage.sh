#!/usr/bin/env bash
# Stage only the given files, and the hunks in the given .patch files.
# Usage: stage.sh <path | file.patch>...
set -euo pipefail

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not inside a git repo: run $0 by absolute path from the repo, not from the skill's directory"; exit 1; }
cd "$(git rev-parse --show-toplevel)" # git prints paths from the root

git reset -q
for item in "$@"; do
  if [[ $item == *.patch ]]; then
    git apply --cached "$item"
  else
    git add -- "$item"
  fi
done
