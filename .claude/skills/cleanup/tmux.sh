#!/usr/bin/env bash
# Exit 1 with a message if the tmux server last loaded .tmux.conf before it
# changed, or runs an older tmux than the one installed.
# Usage: tmux.sh
set -euo pipefail

# @conf_loaded is set by .tmux.conf; a server without it loaded an older copy
read -r loaded version < <(tmux display -p '#{?@conf_loaded,#{@conf_loaded},0} #{version}' 2>/dev/null) || exit 0 # no server
if ((loaded < $(stat -L -f %m ~/.tmux.conf))); then
  echo "the tmux server has not loaded the latest .tmux.conf"
  exit 1
fi
if [[ "tmux $version" != "$(tmux -V)" ]]; then
  echo "the tmux server runs $version, but $(tmux -V) is installed"
  exit 1
fi
