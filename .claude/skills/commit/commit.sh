#!/usr/bin/env bash
# Helpers for the commit skill. Usage: commit.sh <step> [args]
set -euo pipefail

# Exit 1 with a message if there is nothing to commit, or with "staged", nothing staged.
check() {
  local changes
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

# Stage only the given files and .patch files.
stage() {
  git reset -q
  for arg in "$@"; do
    if [[ "$arg" == *.patch ]]; then
      git apply --cached "$arg"
    else
      git add -- "$arg"
    fi
  done
}

# Commit what is staged with a subject and optional body.
commit() {
  git commit -q -m "$1" ${2:+-m "$2"}
  git log -1 --format='%h %s'
}

# Run the command, or just/make lint and test, on each of the last n commits; stop at the first that fails.
test() {
  local cmd=${2:-}
  if [[ -z "$cmd" && -f justfile ]]; then cmd="just lint && just test"
  elif [[ -z "$cmd" && -f Makefile ]]; then cmd="make lint && make test"
  fi
  [[ -n "$cmd" ]] || { echo "no test command: pass one"; exit 2; }
  git rebase --autostash -x "$cmd" "HEAD~$1" ||
    { echo "fix it, git commit --amend, git rebase --continue (or git rebase --abort)"; exit 1; }
}

case "${1:-}" in
  check | scan | diff | stage | commit | test) "$@" ;;
  *)
    echo "usage: commit.sh check [staged] | scan [staged] | diff [staged | path...] | stage <path|file.patch>... | commit <subject> [body] | test <n> [command]" >&2
    exit 1
    ;;
esac
