load helpers

# Run each test with an empty $HOME holding the folders links.sh searches, and
# fake commands on PATH
setup() {
    skill="$BATS_TEST_DIRNAME/../.claude/skills/cleanup"
    t=$BATS_TEST_TMPDIR
    mkdir -p "$t/bin" "$t/home/.config" "$t/home/.claude" "$t/home/.local"
    HOME="$t/home"
    PATH="$t/bin:$PATH"
}

# Stop the real tmux server a test started, even if the test failed
teardown() {
    [ -z "${TMUX_TMPDIR:-}" ] || tmux kill-server 2>/dev/null || true
}

# Write a fake command that logs its arguments, then runs the given shell code
fake() {
    # shellcheck disable=SC2016 # expanded by the fake, not here
    printf '#!/bin/sh\necho "$(basename "$0") $*" >>"%s/log"\n%s\n' "$t" "$2" >"$t/bin/$1"
    chmod +x "$t/bin/$1"
}

# Only broken links into the repo go, at the top of $HOME or deep in a folder
@test "links.sh removes and prints only dangling links into the repo" {
    mkdir -p "$HOME/.config/a/b" "$HOME/other" "$t/dotfiles"
    touch "$t/dotfiles/here"
    ln -s ../dotfiles/gone "$HOME/.zshrc"
    ln -s ../../../dotfiles/gone "$HOME/.config/a/b/c"
    ln -s "$t/dotfiles/here" "$HOME/.config/here"
    ln -s /elsewhere/gone "$HOME/.config/x"
    ln -s ../../dotfiles/gone "$HOME/other/y"

    run "$skill/links.sh"
    [ "$status" -eq 0 ]
    same "$output" "$HOME/.zshrc
$HOME/.config/a/b/c"
    [ ! -L "$HOME/.zshrc" ] && [ ! -L "$HOME/.config/a/b/c" ]
    [ -L "$HOME/.config/here" ] && [ -L "$HOME/.config/x" ] && [ -L "$HOME/other/y" ]
}

# Folders still in use, and the folders searched, stay
@test "links.sh removes the folders its links leave empty" {
    mkdir -p "$HOME/.claude/skills/gone/sub" "$HOME/.claude/skills/kept" "$HOME/.config/a"
    ln -s ../../../../../dotfiles/gone "$HOME/.claude/skills/gone/sub/x"
    ln -s ../../../dotfiles/gone "$HOME/.claude/skills/kept/x"
    touch "$HOME/.claude/skills/kept/y"
    ln -s ../../dotfiles/gone "$HOME/.config/a/x"

    run "$skill/links.sh"
    [ "$status" -eq 0 ]
    [ ! -e "$HOME/.claude/skills/gone" ]
    [ ! -e "$HOME/.config/a" ]
    [ -f "$HOME/.claude/skills/kept/y" ]
    [ -d "$HOME/.config" ]
}

@test "packages.sh installs and cleans up from the repo's Brewfile" {
    # shellcheck disable=SC2016 # expanded by the fake, not here
    fake brew 'echo "  in $PWD" >>"$(dirname "$0")/../log"'
    run "$skill/packages.sh"
    [ "$status" -eq 0 ]
    same "$(cat "$t/log")" "brew bundle install --no-upgrade
  in $(git rev-parse --show-toplevel)
brew bundle cleanup --force
  in $(git rev-parse --show-toplevel)"
}

# Otherwise packages.sh would remove what the justfile installs
@test "the Brewfile lists every package the justfile installs" {
    local pkg
    # shellcheck disable=SC2013 # one package per word
    for pkg in $(grep -o 'brew install[^#]*' justfile | sed 's/brew install//; s/--cask//'); do
        grep -qE "^(brew|cask) \"$pkg\"" Brewfile || { echo "missing: $pkg"; return 1; }
    done
}

@test "tmux.sh passes with no server" {
    fake tmux "exit 1"
    run "$skill/tmux.sh"
    [ "$status" -eq 0 ]
}

@test "tmux.sh fails when the server has not loaded the latest .tmux.conf" {
    touch "$HOME/.tmux.conf"
    fake tmux "echo 1 3.5"
    run "$skill/tmux.sh"
    [ "$status" -eq 1 ]
    same "$output" "the tmux server has not loaded the latest .tmux.conf"
}

# A real server on a private socket
@test "tmux.sh passes once the server reloads .tmux.conf" {
    export TMUX_TMPDIR=$t TMUX=
    cp "$BATS_TEST_DIRNAME/../.tmux.conf" "$HOME/.tmux.conf"
    tmux new -d 3>&- # bats waits for fd 3 to close, which the server would hold
    tmux set -g @conf_loaded 1
    run "$skill/tmux.sh"
    [ "$status" -eq 1 ]
    tmux source-file ~/.tmux.conf
    run "$skill/tmux.sh"
    [ "$status" -eq 0 ]
}

# The fake server reports version 3.4; tmux -V says what is installed
# shellcheck disable=SC2016 # expanded by the fake, not here
@test "tmux.sh fails when the server runs an older tmux" {
    touch "$HOME/.tmux.conf"
    fake tmux 'case $1 in display) echo 9999999999 3.4 ;; -V) echo "tmux 3.5" ;; esac'
    run "$skill/tmux.sh"
    [ "$status" -eq 1 ]
    same "$output" "the tmux server runs 3.4, but tmux 3.5 is installed"
    fake tmux 'case $1 in display) echo 9999999999 3.5 ;; -V) echo "tmux 3.5" ;; esac'
    run "$skill/tmux.sh"
    [ "$status" -eq 0 ]
}
