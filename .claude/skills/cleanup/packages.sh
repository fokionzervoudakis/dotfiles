#!/usr/bin/env bash
# Install the packages the justfile installs that this machine lacks, and print
# each. Keep these lists in step with the justfile's brew install lines.
# Usage: packages.sh
set -euo pipefail

formulae=(
  stow starship zoxide zsh-autosuggestions zsh-syntax-highlighting fzf fzf-tab
  bat eza cloc tmux jq gh betterleaks shellcheck bats-core lazygit git-delta
  neovim tree-sitter-cli ripgrep node openjdk go
)
casks=(ghostty font-hack-nerd-font)

installed=$(brew list -1)
for pkg in "${formulae[@]}"; do
  grep -qx "$pkg" <<<"$installed" || { brew install "$pkg" && echo "$pkg"; }
done
for pkg in "${casks[@]}"; do
  grep -qx "$pkg" <<<"$installed" || { brew install --cask "$pkg" && echo "$pkg"; }
done
