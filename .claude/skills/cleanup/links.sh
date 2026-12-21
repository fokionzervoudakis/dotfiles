#!/usr/bin/env bash
# Remove the links into the dotfiles repo that point at nothing, and print each,
# and the folders that leaves empty.
# Usage: links.sh
set -euo pipefail

# links (-type l) into the repo (-lname) whose target is missing (! test -e)
find ~ -maxdepth 1 -type l -lname '*dotfiles/*' ! -exec test -e {} \; -print -delete
find ~/.config ~/.claude ~/.local -type l -lname '*dotfiles/*' ! -exec test -e {} \; -print |
  while IFS= read -r link; do
    echo "$link"
    rm "$link"
    # remove emptied folders up to ~/.config, ~/.claude or ~/.local
    dir=$(dirname "$link")
    while [[ $(dirname "$dir") != "$HOME" ]] && rmdir "$dir" 2>/dev/null; do
      dir=$(dirname "$dir")
    done
  done
