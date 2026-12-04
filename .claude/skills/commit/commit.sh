#!/usr/bin/env bash
# Helpers for the commit skill. Usage: commit.sh <step> [args]
set -euo pipefail

# Exit 1 with a message if a commit-rest stash is left from an earlier run, or if
# there is nothing to commit, or with "staged", nothing staged.
check() {
  local changes
  if grep -q commit-rest <<<"$(git stash list)"; then
    echo "a commit-rest stash is left from an earlier run: pop or drop it first"
    exit 1
  fi
  if [[ "${1:-}" == staged ]]; then
    changes=$(git diff --cached --name-only)
  else
    changes=$(git status --porcelain)
  fi
  if [[ -z "$changes" ]]; then
    echo "nothing to commit"
    exit 1
  fi
}

# Stage everything (unless "staged") and scan it for secrets; exit 1 if betterleaks is missing or finds one,
# putting back what was staged before.
scan() {
  local index
  if ! command -v betterleaks >/dev/null; then
    echo "betterleaks is not installed"
    exit 1
  fi
  index=$(git write-tree)
  [[ "${1:-}" == staged ]] || git add -A
  betterleaks git --pre-commit --staged --no-banner || { git read-tree "$index"; exit 1; }
}

# Show all uncommitted changes, staged or not, optionally for the given paths only;
# with "staged", only the staged changes.
diff() {
  if [[ "${1:-}" == staged ]]; then
    git diff --cached
  else
    git diff HEAD -- "$@"
  fi
}

# Stage only the given files and .patch files, and stash everything else.
stage() {
  git reset -q
  for arg in "$@"; do
    if [[ "$arg" == *.patch ]]; then
      git apply --cached "$arg"
    else
      git add -- "$arg"
    fi
  done
  git stash push -q --keep-index --include-untracked -m commit-rest
}

# Bring back the stashed rest: copy the files back and drop the stash; unlike
# stash pop, this can't conflict.
stop() {
  grep -q commit-rest <<<"$(git stash list -1)" || return 0
  git restore --source='stash@{0}' --worktree -- :/
  if git rev-parse -q --verify 'stash@{0}^3' >/dev/null; then
    git archive 'stash@{0}^3' | tar -x -C "$(git rev-parse --show-toplevel)"
  fi
  git stash drop -q
}

# Commit the staged group with a subject and optional body, then bring back the
# stashed rest, even if the commit fails.
commit() {
  if [[ $# -ge 2 ]]; then
    git commit -q -m "$1" -m "$2" || { stop; exit 1; }
  else
    git commit -q -m "$1" || { stop; exit 1; }
  fi
  stop
  git log -1 --format='%h %s'
}

case "${1:-}" in
  check | scan | diff | stage | commit | stop) "$@" ;;
  *)
    echo "usage: commit.sh check [staged] | scan [staged] | diff [staged | path...] | stage <path|file.patch>... | commit <subject> [body] | stop" >&2
    exit 1
    ;;
esac
