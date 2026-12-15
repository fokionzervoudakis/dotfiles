#!/usr/bin/env bash
# Run the command on each of the last n commits, oldest first, and stop at the
# first that fails. With no command, run whichever of lint and test the
# justfile or Makefile has.
# Usage: test.sh <n> [command]
set -euo pipefail

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not inside a git repo: run $0 by absolute path from the repo, not from the skill's directory"; exit 1; }

count=$1
cmd=${2:-}

if [[ -z $cmd ]]; then
  for recipe in lint test; do
    if [[ -f justfile ]]; then
      just --show "$recipe" >/dev/null 2>&1 || continue
      cmd+="${cmd:+ && }just $recipe"
    elif [[ -f Makefile ]]; then
      make -n "$recipe" >/dev/null 2>&1 || continue
      cmd+="${cmd:+ && }make $recipe"
    fi
  done
fi
if [[ -z $cmd ]]; then
  echo "no test command: pass one"
  exit 2
fi

# the last n commits include the root commit when HEAD~n does not exist
base=HEAD~$count
if ! git rev-parse -q --verify "$base^{commit}" >/dev/null; then
  base=--root
fi

if ! git rebase --autostash -x "$cmd" "$base"; then
  echo "fix it, git commit --amend, git rebase --continue (or git rebase --abort)"
  exit 1
fi
