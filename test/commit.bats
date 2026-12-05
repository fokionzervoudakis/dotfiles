load helpers

# Run each test in a new repo with one commit holding a 20-line file a and a file b;
# the repo sits in a subfolder so patches can be written outside it
setup() {
    script="$BATS_TEST_DIRNAME/../.claude/skills/commit/commit.sh"
    mkdir "$BATS_TEST_TMPDIR/repo"
    cd "$BATS_TEST_TMPDIR/repo" || return 1
    git init -q
    git config user.name test
    git config user.email test@example.com
    seq 1 20 >a
    echo b >b
    git add -A
    git commit -qm init
}

@test "commit.sh check fails when there is nothing to commit" {
    run "$script" check
    [ "$status" -eq 1 ]
    same "$output" "nothing to commit"
}

@test "commit.sh check staged fails when nothing is staged" {
    echo a2 >>a
    run "$script" check staged
    [ "$status" -eq 1 ]
    same "$output" "nothing to commit"
}

# A fake betterleaks that always finds a secret
@test "commit.sh scan puts back what was staged when it finds a secret" {
    mkdir ../bin
    printf '#!/bin/sh\nexit 1\n' >../bin/betterleaks
    chmod +x ../bin/betterleaks
    echo b2 >>b
    git add b
    echo a2 >>a

    PATH="$PWD/../bin:$PATH" run "$script" scan
    [ "$status" -eq 1 ]
    same "$(git status --porcelain | paste -sd ' ' -)" " M a M  b"
}

# Two groups: the first takes the top hunk of a plus all of b, the second takes
# the bottom hunk of a plus a new file; nothing should be left over
@test "commit.sh commits two groups, one file split between them" {
    sed -i.bak -e 's/^1$/1x/' -e 's/^20$/20x/' a && rm a.bak
    echo b2 >>b
    echo new >new
    "$script" diff a | awk '/^@@/{n++} n<2' >../top.patch

    "$script" stage ../top.patch b
    "$script" commit "first" "the reason"
    "$script" stage a new
    "$script" commit "second"

    same "$(git log --format=%s | paste -sd ' ' -)" "second first init"
    same "$(git log -1 --skip=1 --format=%b)" "the reason"
    same "$(git show --format= --name-only HEAD~1 | paste -sd ' ' -)" "a b"
    same "$(git status --porcelain)" ""
}

# Adjacent lines: the rest of the file stays in the working tree
@test "commit.sh commits part of a file changed on adjacent lines" {
    sed -i.bak 's/^1$/1x/' a && rm a.bak
    "$script" diff a >../top.patch
    sed -i.bak 's/^2$/2x/' a && rm a.bak

    "$script" stage ../top.patch
    "$script" commit "first"

    same "$(git show HEAD:a | head -2 | paste -sd ' ' -)" "1x 2"
    same "$(head -2 a | paste -sd ' ' -)" "1x 2x"
    same "$(git status --porcelain)" " M a"
}

@test "commit.sh commit leaves everything in place when the commit fails" {
    mkdir ../hooks
    printf '#!/bin/sh\nexit 1\n' >../hooks/pre-commit
    chmod +x ../hooks/pre-commit
    git config core.hooksPath ../hooks
    echo b2 >>b
    echo a2 >>a
    "$script" stage b

    run "$script" commit "first"
    [ "$status" -eq 1 ]
    same "$(git log --format=%s)" "init"
    same "$(git status --porcelain | paste -sd ' ' -)" " M a M  b"
}

@test "commit.sh test without a command fails when there is no justfile or Makefile" {
    run "$script" test 1
    [ "$status" -eq 2 ]
    same "$output" "no test command: pass one"
}

# A Makefile whose lint and test leave marks, committed so the rebase runs them
@test "commit.sh test without a command runs make lint and test" {
    printf 'lint:\n\ttouch ../linted\ntest:\n\ttouch ../tested\n' >Makefile
    git add Makefile && git commit -qm make

    "$script" test 1
    [ -f ../linted ] && [ -f ../tested ]
}

@test "commit.sh test passes when every commit passes" {
    echo ok >c && git add c && git commit -qm c
    echo ok >d && git add d && git commit -qm d

    run "$script" test 2 '! grep -q BAD c d 2>/dev/null'
    [ "$status" -eq 0 ]
    same "$(git log --format=%s | paste -sd ' ' -)" "d c init"
}

# The first of two commits is broken; the rebase stops there, not at the second
@test "commit.sh test stops at the first commit that fails" {
    echo BAD >c && git add c && git commit -qm c
    echo ok >d && git add d && git commit -qm d

    run "$script" test 2 '! grep -q BAD c'
    [ "$status" -eq 1 ]
    [[ "$output" == *"git rebase --continue"* ]]
    same "$(git log -1 --format=%s)" "c"
    [ -d .git/rebase-merge ]
}

@test "commit.sh check passes with only an untracked file" {
    echo new >new
    run "$script" check
    [ "$status" -eq 0 ]
}

@test "commit.sh check staged passes once something is staged" {
    echo a2 >>a
    git add a
    run "$script" check staged
    [ "$status" -eq 0 ]
}

# A PATH holding git and bash but no betterleaks
@test "commit.sh scan fails when betterleaks is missing and stages nothing" {
    mkdir ../bin
    ln -s "$(command -v git)" ../bin/git
    echo a2 >>a
    PATH="$PWD/../bin:/bin" run "$script" scan
    [ "$status" -eq 1 ]
    same "$output" "betterleaks is not installed"
    same "$(git status --porcelain)" " M a"
}

# A fake betterleaks that finds nothing
@test "commit.sh scan stages every change, untracked and deleted included, when clean" {
    mkdir ../bin
    printf '#!/bin/sh\nexit 0\n' >../bin/betterleaks
    chmod +x ../bin/betterleaks
    echo a2 >>a
    rm b
    echo new >new
    PATH="$PWD/../bin:$PATH" run "$script" scan
    [ "$status" -eq 0 ]
    same "$(git status --porcelain | paste -sd ' ' -)" "M  a D  b A  new"
}

@test "commit.sh scan staged leaves unstaged changes unstaged" {
    mkdir ../bin
    printf '#!/bin/sh\nexit 0\n' >../bin/betterleaks
    chmod +x ../bin/betterleaks
    echo b2 >>b
    git add b
    echo a2 >>a
    echo new >new
    PATH="$PWD/../bin:$PATH" run "$script" scan staged
    [ "$status" -eq 0 ]
    same "$(git status --porcelain | paste -sd ' ' -)" " M a M  b ?? new"
}

@test "commit.sh diff shows staged and unstaged changes, limited to the paths given" {
    echo a2 >>a
    echo b2 >>b
    git add b
    same "$("$script" diff | grep '^+[ab]' | paste -sd ' ' -)" "+a2 +b2"
    same "$("$script" diff a | grep '^+[ab]' | paste -sd ' ' -)" "+a2"
    same "$("$script" diff staged | grep '^+[ab]' | paste -sd ' ' -)" "+b2"
}

# The group replaces whatever was staged before, and a deleted file is a valid path
@test "commit.sh stage unstages files outside the group and stages a deletion" {
    echo a2 >>a
    git add a
    rm b
    "$script" stage b
    same "$(git status --porcelain | paste -sd ' ' -)" " M a D  b"
}

@test "commit.sh commit keeps a body with spaces, and adds none without one" {
    echo a2 >>a && git add a
    "$script" commit "with body" "a reason with  two spaces"
    same "$(git log -1 --format=%b)" "a reason with  two spaces"
    echo b2 >>b && git add b
    run "$script" commit "no body"
    same "$output" "$(git rev-parse --short HEAD) no body"
    same "$(git log -1 --format=%b)" ""
}

@test "commit.sh commit fails when nothing is staged" {
    echo a2 >>a
    run "$script" commit "first"
    [ "$status" -eq 1 ]
    same "$(git log --format=%s)" "init"
}

# Both files leave a mark; only the justfile's should appear
@test "commit.sh test without a command prefers the justfile over the Makefile" {
    printf 'lint:\n\ttouch ../made\ntest:\n\ttrue\n' >Makefile
    printf 'lint:\n\ttouch ../justed\ntest:\n\ttrue\n' >justfile
    git add -A && git commit -qm tools

    "$script" test 1
    [ -f ../justed ] && [ ! -f ../made ]
}

@test "commit.sh test with a command ignores the justfile" {
    printf 'lint:\n\tfalse\ntest:\n\tfalse\n' >justfile
    git add justfile && git commit -qm just

    run "$script" test 1 true
    [ "$status" -eq 0 ]
}

# The command logs the commit it runs on: each commit is tested in turn, oldest
# first, with its own tree, and an unchanged history keeps its hashes
@test "commit.sh test runs on each of the last n commits only, oldest first" {
    for f in c d e; do echo "$f" >"$f" && git add "$f" && git commit -qm "$f"; done
    head=$(git rev-parse HEAD)

    # shellcheck disable=SC2016 # expanded by the rebase, not here
    "$script" test 2 'echo "$(git log -1 --format=%s):$(ls | paste -sd , -)" >>../seen'
    same "$(paste -sd ' ' ../seen)" "d:a,b,c,d e:a,b,c,d,e"
    same "$(git rev-parse HEAD)" "$head"
}

# The middle commit is broken: the one after it is never tested
@test "commit.sh test does not test commits after the one that fails" {
    for f in c d e; do echo "$f" >"$f" && git add "$f" && git commit -qm "$f"; done

    # shellcheck disable=SC2016 # expanded by the rebase, not here
    run "$script" test 3 'git log -1 --format=%s >>../seen; [ "$(git log -1 --format=%s)" != d ]'
    [ "$status" -eq 1 ]
    same "$(paste -sd ' ' ../seen)" "c d"
    git rebase --abort
    same "$(git log --format=%s | paste -sd ' ' -)" "e d c init"
}

# With staged, unstaged work is still around when the tests run
@test "commit.sh test puts unstaged changes back after testing" {
    echo c >c && git add c && git commit -qm c
    echo a2 >>a
    echo new >new

    run "$script" test 1 true
    [ "$status" -eq 0 ]
    same "$(git status --porcelain | paste -sd ' ' -)" " M a ?? new"
}

# Fixing the failing commit and continuing finishes the rebase
@test "commit.sh test can be fixed with amend and continue" {
    echo BAD >c && git add c && git commit -qm c
    echo ok >d && git add d && git commit -qm d

    run "$script" test 2 '! grep -q BAD c'
    [ "$status" -eq 1 ]
    echo ok >c && git add c && git commit -q --amend --no-edit
    GIT_EDITOR=true git rebase --continue
    same "$(git log --format=%s | paste -sd ' ' -)" "d c init"
    same "$(git show HEAD~1:c)" "ok"
    [ ! -d .git/rebase-merge ]
}
