#!/usr/bin/env bash
# Exit 1 with a message unless this runs inside tmux and a git repo.
# Usage: check.sh
set -euo pipefail

if [[ -z ${TMUX:-} ]]; then
  echo "not inside tmux"
  exit 1
fi
if ! git rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "not inside a git repo"
  exit 1
fi
