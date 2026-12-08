#!/usr/bin/env bash
# Exit 1 with a message if the tmux server started before .tmux.conf changed,
# or runs an older tmux than the one installed.
# Usage: tmux.sh
set -euo pipefail

read -r started version < <(tmux display -p '#{start_time} #{version}' 2>/dev/null) || exit 0 # no server
if ((started < $(stat -L -f %m ~/.tmux.conf))); then
  echo "the tmux server is older than .tmux.conf"
  exit 1
fi
if [[ "tmux $version" != "$(tmux -V)" ]]; then
  echo "the tmux server runs $version, but $(tmux -V) is installed"
  exit 1
fi
