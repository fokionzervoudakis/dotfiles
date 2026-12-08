#!/usr/bin/env bash
# Print the vim.pack plugins that nothing loads.
# Usage: plugins.sh
set -euo pipefail

nvim --headless -c 'lua for _, p in ipairs(vim.pack.get()) do if not p.active then io.write(p.spec.name, "\n") end end' +qa
