#!/usr/bin/env bash
# Helpers for the improve skill. Usage: improve.sh <step> [args]
set -euo pipefail

# Print the newest default-branch commit, which merges can't rewrite; exit 1 if
# the branch changed the given files.
stamp() {
  local base
  base=$(git merge-base HEAD origin/HEAD)
  if git diff --quiet "$base" HEAD -- "$@"; then
    git rev-parse --short "$base"
  else
    echo "the files differ from origin's default branch; log this after the branch merges" >&2
    exit 1
  fi
}

case "${1:-}" in
  stamp)
    shift
    stamp "$@"
    ;;
  *)
    echo "usage: improve.sh stamp <files>" >&2
    exit 1
    ;;
esac
