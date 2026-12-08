#!/usr/bin/env bash
# Stage only the given files, and the hunks in the given .patch files.
# Usage: stage.sh <path | file.patch>...
set -euo pipefail

git reset -q
for item in "$@"; do
  if [[ $item == *.patch ]]; then
    git apply --cached "$item"
  else
    git add -- "$item"
  fi
done
