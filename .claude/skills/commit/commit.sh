#!/usr/bin/env bash
# Commit what is staged, and print the new commit's short hash and subject.
# Usage: commit.sh <subject> [body]
set -euo pipefail

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not inside a git repo: run $0 by absolute path from the repo, not from the skill's directory"; exit 1; }

subject=$1
body=${2:-}

if [[ -n $body ]]; then
  git commit -q -m "$subject" -m "$body"
else
  git commit -q -m "$subject"
fi
git log -1 --format='%h %s'
