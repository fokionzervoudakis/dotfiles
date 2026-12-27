#!/usr/bin/env bash
# Exit 1 with a message if a merge, rebase, cherry-pick or revert is unfinished,
# or if there is nothing to commit; with "staged", if nothing is staged.
# Usage: check.sh [staged]
set -euo pipefail

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not inside a git repo: run $0 by absolute path from the repo, not from the skill's directory"; exit 1; }

# stage.sh's reset and test.sh's rebase would break these
for state in rebase-merge:rebase rebase-apply:rebase MERGE_HEAD:merge CHERRY_PICK_HEAD:cherry-pick REVERT_HEAD:revert; do
  if [[ -e $(git rev-parse --git-path "${state%%:*}") ]]; then
    echo "a ${state#*:} is in progress: finish or abort it first"
    exit 1
  fi
done

if [[ ${1:-} == staged ]]; then
  changes=$(git diff --cached --name-only)
else
  changes=$(git status --porcelain)
fi

if [[ -z $changes ]]; then
  echo "nothing to commit"
  exit 1
fi
