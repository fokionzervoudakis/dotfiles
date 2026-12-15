---
name: cleanup
description: Bring this machine back in line with the dotfiles repo.
disable-model-invocation: true
---

# Cleanup

Make this machine match the dotfiles repo.

```
cleanup

1. stow      link the repo into $HOME       conflict → ask
2. links     remove dangling links
3. packages  match brew to the Brewfile
4. plugins   find orphaned plugins          found → ask
5. tmux      check the server               stale → ask
6. ask       about the rest                 nothing → skip
7. verify    the machine
8. report    what changed or is left
9. restart   tmux, if approved              → stop
```

**Steps**

The scripts are in this skill's directory. Run them by absolute path from the dotfiles repo; don't `cd` into the skill's directory, because steps such as `just stow` need the repo.

1. `just stow`. If it reports a conflict, diff that file against the repo's copy; never delete it.

2. `links.sh`.

3. `packages.sh`.

4. `plugins.sh`.

5. `tmux.sh`.

6. List each conflict, plugin and stale server, numbered, with its fix, and ask with AskUserQuestion: All, Pick, None. On Pick, ask which numbers. Run what was approved, except the tmux restart.
   - Conflict: resolve it with the user, then `just stow`.
   - Plugin: `nvim --headless -c "lua vim.pack.del({ '<name>' })" +qa`.
   - Stale server: `tmux kill-server`, which closes every tmux session.

7. `just health`. If it fails, show what failed.

8. Report under **Done**, **Removed** and **Left**, one line per item, leaving out empty headings. If nothing changed: `Machine matches the repo - nothing to clean up.`

9. If the restart was approved, run `tmux kill-server` last. If `$TMUX` is set it ends this session, so first tell the user to run `tmux`, then `claude --continue`.

