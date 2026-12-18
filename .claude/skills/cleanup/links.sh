#!/usr/bin/env bash
# Remove the links into the dotfiles repo that point at nothing, and print each.
# Usage: links.sh
set -euo pipefail

# links (-type l) into the repo (-lname) whose target is missing (! test -e)
find ~ -maxdepth 1 -type l -lname '*dotfiles/*' ! -exec test -e {} \; -print -delete
find ~/.config ~/.claude ~/.local -type l -lname '*dotfiles/*' ! -exec test -e {} \; -print -delete
