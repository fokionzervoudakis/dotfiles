#!/usr/bin/env bash
# Open a background tmux window running Claude in a new worktree, with the
# prompt in a file, and print the worktree's name. If a worktree already uses
# the name, add -2, -3, ... until one does not.
# Usage: start.sh <name> <prompt file>
set -euo pipefail

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not inside a git repo: run $0 by absolute path from the repo, not from the skill's directory"; exit 1; }

base=$1
prompt_file=$2

root=$(git rev-parse --show-toplevel)
name=$base
n=1
while [[ -e $root/.claude/worktrees/$name ]]; do
  n=$((n + 1))
  name=$base-$n
done

# tmux runs this string in a shell. cat reads the prompt there, because tmux
# rejects commands over ~16 KB, so the prompt can't be passed as an argument.
tmux new-window -d -c "$PWD" "claude --worktree '$name' \"\$(cat '$prompt_file')\""
echo "$name"
