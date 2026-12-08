#!/usr/bin/env bash
# Show all uncommitted changes, staged or not, optionally for the given paths
# only; with "staged", only the staged changes.
# Usage: diff.sh [staged | <path>...]
set -euo pipefail

if [[ ${1:-} == staged ]]; then
  git diff --cached
else
  git diff HEAD -- "$@"
fi
