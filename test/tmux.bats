load helpers

# The tmux scripts run only when a key is pressed, so the tests below run them
# against a throwaway tmux server: windows a, b and c in one session and d in a
# second. No terminal is attached to it, so the scripts get a tmux that writes
# "switch window" to a log, drops "show message" and passes everything else on.

# 3>&- keeps the server from holding bats' output open, which would hang the run
t() { tmux -L dotfiles-test-scripts "$@" 3>&-; }

setup_file() {
    cd "$BATS_TEST_DIRNAME/.." || return 1
    tmp=$(cd "$BATS_FILE_TMPDIR" && pwd -P) # tmux reports directories with symlinks resolved
    export tmp
    t kill-server 2>/dev/null || true # left over if an earlier run was cut short

    mkdir -p "$tmp/bin" "$tmp/home/alpha"
    cat >"$tmp/bin/tmux" <<FAKE
#!/bin/sh
case "\$1 \$2" in
"switch-client "*) echo "\$*" >>"$tmp/log" ;;
"display-message -p") exec "$(command -v tmux)" "\$@" ;; # a question, not a message
"display-message "*) ;;
*) exec "$(command -v tmux)" "\$@" ;;
esac
FAKE
    # pick-dir asks zoxide for its directories; #S is tmux's short form for the session name
    mkdir "$tmp/home/notes#S"
    printf '#!/bin/sh\necho "%s"\necho "%s"\n' "$tmp/home/alpha" "$tmp/home/notes#S" >"$tmp/bin/zoxide"
    chmod +x "$tmp/bin/tmux" "$tmp/bin/zoxide"

    t -f /dev/null new-session -d -s s1 -c "$tmp/home/alpha" 'sleep 600'
    t set -g default-command 'sleep 600' # what the other windows run
    win_a=$(t display-message -p -t s1 '#{window_id}')
    pane_a=$(t display-message -p -t s1 '#{pane_id}')
    win_b=$(t new-window -d -t s1: -P -F '#{window_id}' -c "$tmp/home")
    win_c=$(t new-window -d -t s1: -P -F '#{window_id}' -c "$tmp/home")
    win_d=$(t new-session -d -s s2 -P -F '#{window_id}' -c "$tmp/home")
    # what tmux puts in $TMUX inside a pane; it is how a script finds its server
    tmux_env=$(t display-message -p '#{socket_path},#{pid},0')
    # The command the jump key runs, as written in .tmux.conf
    next_claude_binding=$(sed -n 's/.*run-shell "\(.*next-claude.*\)"$/\1/p' .tmux.conf)
    export win_a pane_a win_b win_c win_d tmux_env next_claude_binding
}

teardown_file() {
    t kill-server 2>/dev/null || true
}

# Run a script against the throwaway server. $1 is what is typed into fzf,
# which with --filter prints the matches instead of opening.
run_script() {
    local typed=$1
    shift
    : >"$tmp/log"
    PATH="$tmp/bin:$PATH" TMUX="$tmux_env" FZF_DEFAULT_OPTS="--filter=$typed" "$@"
}

# The id of the window the last script switched to, or nothing. tmux resolves
# whatever the script passed, so a script may name the window any way tmux accepts.
switched() {
    local target
    target=$(sed -n 's/^switch-client -t //p' "$tmp/log")
    [ -z "$target" ] || t display-message -p -t "$target" '#{window_id}'
}

# Set the Claude state of windows a, b, c and d; - clears it
marks() {
    local w
    for w in "$win_a" "$win_b" "$win_c" "$win_d"; do
        if [ "$1" = - ]; then t set -wqu -t "$w" @claude; else t set -w -t "$w" @claude "$1"; fi
        shift
    done
}

# Press the key in window $1; it should switch to window $2, or nowhere if $2 is
# empty. tmux fills in the binding's #{...} for that window, as it does on a real
# key press, so a binding that stops passing the window fails here too.
next_claude() {
    local cmd
    cmd=$(t display-message -p -t "$1" "$next_claude_binding")
    run_script '' sh -c "${cmd#\~/}" || return 1 # ~/.config/... is .config/... in the repo
    same "$(switched)" "$2"
}

# Type $1; it should switch to window $2
pick_window() {
    run_script "$1" .config/tmux/pick-window || return 1
    same "$(switched)" "$2"
}

# Type $1 with $HOME set to the throwaway home; a new window should open in
# directory $2. The window is closed again so the other tests see the same four.
pick_dir() {
    local before new
    before=$(t list-windows -a -F '#{window_id}')
    HOME="$tmp/home" run_script "$1" .config/tmux/pick-dir || return 1
    new=$(t list-windows -a -F '#{window_id}' | grep -vxF "$before") || true
    same "$(t display-message -p -t "$new" '#{pane_current_path}')" "$2" || return 1
    t kill-window -t "$new"
}

# Press key $1 in window b (in $tmp/home; its session is in alpha); the new pane
# should open in $tmp/home. $2 is the -t target. The pane is closed afterwards.
new_pane() {
    local cmd new
    cmd=$(sed -n "s/^bind $1 //p" .tmux.conf)
    [ -n "$cmd" ] || { echo "no binding for $1 in .tmux.conf"; return 1; }
    cmd=$(t display-message -p -t "$win_b" "$cmd")
    new=$(eval "t $cmd -d -P -F '#{pane_id}' -t '$2'") || return 1
    same "$(t display-message -p -t "$new" '#{pane_current_path}')" "$tmp/home" || return 1
    t kill-pane -t "$new"
}

# Run each hook that writes the tab mark, as Claude would from window a; what it
# leaves there must be a state the tab formats and next-claude know. A wrong
# state fails silently: the * never shows and the jump key finds nothing.
@test "claude hooks write known states" {
    local cmd state ran=0
    while IFS= read -r cmd; do
        TMUX="$tmux_env" TMUX_PANE="$pane_a" sh -c "$cmd"
        state=$(t show-options -wqv -t "$win_a" @claude)
        case $state in
        working | blocked | 'done' | error | '') ran=1 ;;
        *) echo "unknown state '$state' from: $cmd"; return 1 ;;
        esac
    done < <(jq -r '.. | .command? // empty | select(test("@claude"))' .claude/settings.json)
    [ "$ran" = 1 ] || { echo 'found no hooks that write @claude'; return 1; }
}

# Claude runs PostToolUse only when a tool succeeds, so a failed one needs its own hook
@test "a blocked mark clears when the approved tool runs, even if it fails" {
    local event cmd
    for event in PostToolUse PostToolUseFailure; do
        marks blocked - - -
        cmd=$(jq -r ".hooks.${event}[]?.hooks[].command" .claude/settings.json)
        TMUX="$tmux_env" TMUX_PANE="$pane_a" sh -c "$cmd"
        same "$(t show-options -wqv -t "$win_a" @claude)" working
    done
}

# Claude finishes in window a, which is on screen, in c, which is not, and in d,
# which is in a session nobody is attached to. A control-mode client (-C) counts
# as attached without a terminal, and tmux runs the script before detaching it.
@test "a turn that ends marks its window unless it is on screen" {
    local event cmd state w
    mkfifo "$tmp/stdin"
    exec 4<>"$tmp/stdin" # an input that never ends, or the client would leave early
    for event in Stop StopFailure; do
        marks working - working working
        cmd=$(jq -r ".hooks.${event}[]?.hooks[].command" .claude/settings.json)
        for w in "$win_a" "$win_c" "$win_d"; do
            printf "export TMUX='%s' TMUX_PANE='%s'\n%s\n" "$tmux_env" "$(t display-message -p -t "$w" '#{pane_id}')" "$cmd"
        done >"$tmp/finish"
        env -u TMUX tmux -L dotfiles-test-scripts -C attach -t s1 \; run-shell "sh '$tmp/finish'" \; detach-client <&4 >/dev/null 3>&-
        state='done'
        [ "$event" = Stop ] || state=error
        same "$(t show-options -wqv -t "$win_a" @claude)" ''
        same "$(t show-options -wqv -t "$win_c" @claude)" "$state"
        same "$(t show-options -wqv -t "$win_d" @claude)" "$state"
    done
    exec 4>&-
}

@test "next-claude skips a working window" {
    marks - working 'done' blocked
    next_claude "$win_a" "$win_c"
}

@test "next-claude goes on into the next session" {
    marks - working 'done' blocked
    next_claude "$win_c" "$win_d"
}

@test "next-claude wraps past the last window" {
    marks - working 'done' blocked
    next_claude "$win_d" "$win_c"
}

@test "next-claude stops at a failed window" {
    marks - working error -
    next_claude "$win_a" "$win_c"
}

@test "next-claude stays put when nothing is waiting elsewhere" {
    marks 'done' working - -
    next_claude "$win_a" ''
}

# alpha is the name of window a's directory
@test "pick-window switches to the pick" {
    pick_window alpha "$win_a"
}

# ^ matches only at the start of the line, so the list must show $HOME as ~
@test "pick-dir lists home as ~ and opens the pick" {
    pick_dir '^~/alpha' "$tmp/home/alpha"
}

# tmux would otherwise turn the #S into the session name and open the window elsewhere
@test "pick-dir opens a directory with # in its name" {
    pick_dir 'notes' "$tmp/home/notes#S"
}

@test "splits open in the current pane's directory" {
    new_pane "'-'" "$win_b"
    new_pane "'|'" "$win_b"
}

@test "new windows open in the current pane's directory" {
    new_pane c s1:
}

# Load the hooks from .tmux.conf, then visit windows b, c and e: visited done and
# error marks clear; blocked and unvisited ones stay.
# The jump into another session needs an attached client, which this server has
# none of, so that hook is only checked by hand.
@test "visiting a finished window clears its mark" {
    local line
    while IFS= read -r line; do
        eval "t $line"
    done < <(grep '^set-hook ' .tmux.conf)
    marks 'done' blocked 'done' -
    t new-window -d -t s1: -n e # window e, failed, closed again below
    t set -w -t s1:e @claude error
    t select-window -t "$win_b"
    t select-window -t "$win_c"
    t select-window -t s1:e
    same "$(t show-options -wqv -t "$win_a" @claude)" 'done'
    same "$(t show-options -wqv -t "$win_b" @claude)" blocked
    same "$(t show-options -wqv -t "$win_c" @claude)" ''
    same "$(t show-options -wqv -t s1:e @claude)" ''
    t kill-window -t s1:e
    t set-hook -gu session-window-changed
    t set-hook -gu client-session-changed
    t select-window -t "$win_a" # put s1 back on window a for the other tests
}
