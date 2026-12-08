#!/usr/bin/env bash
# Commit what is staged, and print the new commit's short hash and subject.
# Usage: commit.sh <subject> [body]
set -euo pipefail

subject=$1
body=${2:-}

if [[ -n $body ]]; then
  git commit -q -m "$subject" -m "$body"
else
  git commit -q -m "$subject"
fi
git log -1 --format='%h %s'
