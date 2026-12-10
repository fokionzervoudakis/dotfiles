#!/usr/bin/env bash
# Run the command on each of the last n commits, oldest first, and stop at the
# first that fails. With no command, run lint and test from the justfile or
# Makefile.
# Usage: test.sh <n> [command]
set -euo pipefail

count=$1
cmd=${2:-}

if [[ -z $cmd && -f justfile ]]; then
  cmd="just lint && just test"
elif [[ -z $cmd && -f Makefile ]]; then
  cmd="make lint && make test"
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
