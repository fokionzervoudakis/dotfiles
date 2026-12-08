#!/usr/bin/env bash
# Exit 1 with a message if there is nothing to commit; with "staged", if
# nothing is staged.
# Usage: check.sh [staged]
set -euo pipefail

if [[ ${1:-} == staged ]]; then
  changes=$(git diff --cached --name-only)
else
  changes=$(git status --porcelain)
fi

if [[ -z $changes ]]; then
  echo "nothing to commit"
  exit 1
fi
