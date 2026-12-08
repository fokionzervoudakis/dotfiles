#!/usr/bin/env bash
# Make this machine's Homebrew packages match the repo's Brewfile: install what
# it lists, upgrading nothing, and remove what it does not list.
# Usage: packages.sh
set -euo pipefail
export HOMEBREW_NO_AUTO_UPDATE=1

cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
brew bundle install --no-upgrade
brew bundle cleanup --force
