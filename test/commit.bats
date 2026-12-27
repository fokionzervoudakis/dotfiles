load helpers

# Run each test in a new repo with one commit holding a 20-line file a and a file b;
# the repo sits in a subfolder so patches can be written outside it
setup() {
    skill="$BATS_TEST_DIRNAME/../.claude/skills/commit"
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

@test "check.sh fails when there is nothing to commit" {
    run "$skill/check.sh"
    [ "$status" -eq 1 ]
    same "$output" "nothing to commit"
}

@test "check.sh staged fails when nothing is staged" {
    echo a2 >>a
    run "$skill/check.sh" staged
    [ "$status" -eq 1 ]
    same "$output" "nothing to commit"
}

# Each one hits a conflict, so git stops partway
@test "check.sh fails while a merge, rebase, cherry-pick or revert is unfinished" {
    git switch -qc other
    echo other >b
    git commit -qam other
    git switch -q -
    echo b2 >b
    git commit -qam b2
    echo b3 >b
    git commit -qam b3

    local step
    for step in "merge other" "rebase other" "cherry-pick other" "revert HEAD~1"; do
        # shellcheck disable=SC2086 # split into the command and its argument
        run git $step
        [ "$status" -ne 0 ]
        echo resolved >b
        git add b
        run "$skill/check.sh"
        [ "$status" -eq 1 ]
        same "$output" "a ${step%% *} is in progress: finish or abort it first"
        git "${step%% *}" --abort
    done
}

# A fake betterleaks that always finds a secret
@test "scan.sh puts back what was staged when it finds a secret" {
    mkdir ../bin
    printf '#!/bin/sh\nexit 1\n' >../bin/betterleaks
    chmod +x ../bin/betterleaks
    echo b2 >>b
    git add b
    echo a2 >>a

    PATH="$PWD/../bin:$PATH" run "$skill/scan.sh"
    [ "$status" -eq 1 ]
    same "$(git status --porcelain | paste -sd ' ' -)" " M a M  b"
}

# Two groups: the first takes the top hunk of a plus all of b, the second takes
# the bottom hunk of a plus a new file; nothing should be left over
@test "commits two groups, one file split between them" {
    sed -i.bak -e 's/^1$/1x/' -e 's/^20$/20x/' a && rm a.bak
    echo b2 >>b
    echo new >new
    "$skill/diff.sh" a | awk '/^@@/{n++} n<2' >../top.patch

    "$skill/stage.sh" ../top.patch b
    "$skill/commit.sh" "first" "the reason"
    "$skill/stage.sh" a new
    "$skill/commit.sh" "second"

    same "$(git log --format=%s | paste -sd ' ' -)" "second first init"
    same "$(git log -1 --skip=1 --format=%b)" "the reason"
    same "$(git show --format= --name-only HEAD~1 | paste -sd ' ' -)" "a b"
    same "$(git status --porcelain)" ""
}

# Adjacent lines: the rest of the file stays in the working tree
@test "commits part of a file changed on adjacent lines" {
    sed -i.bak 's/^1$/1x/' a && rm a.bak
    "$skill/diff.sh" a >../top.patch
    sed -i.bak 's/^2$/2x/' a && rm a.bak

    "$skill/stage.sh" ../top.patch
    "$skill/commit.sh" "first"

    same "$(git show HEAD:a | head -2 | paste -sd ' ' -)" "1x 2"
    same "$(head -2 a | paste -sd ' ' -)" "1x 2x"
    same "$(git status --porcelain)" " M a"
}

@test "commit.sh leaves everything in place when the commit fails" {
    mkdir ../hooks
    printf '#!/bin/sh\nexit 1\n' >../hooks/pre-commit
    chmod +x ../hooks/pre-commit
    git config core.hooksPath ../hooks
    echo b2 >>b
    echo a2 >>a
    "$skill/stage.sh" b

    run "$skill/commit.sh" "first"
    [ "$status" -eq 1 ]
    same "$(git log --format=%s)" "init"
    same "$(git status --porcelain | paste -sd ' ' -)" " M a M  b"
}

@test "test.sh without a command fails when there is no justfile or Makefile" {
    run "$skill/test.sh" 1
    [ "$status" -eq 2 ]
    same "$output" "no test command: pass one"
}

# A Makefile whose lint and test leave marks, committed so the rebase runs them
@test "test.sh without a command runs make lint and test" {
    printf 'lint:\n\ttouch ../linted\ntest:\n\ttouch ../tested\n' >Makefile
    git add Makefile && git commit -qm make

    "$skill/test.sh" 1
    [ -f ../linted ] && [ -f ../tested ]
}

@test "test.sh passes when every commit passes" {
    echo ok >c && git add c && git commit -qm c
    echo ok >d && git add d && git commit -qm d

    run "$skill/test.sh" 2 '! grep -q BAD c d 2>/dev/null'
    [ "$status" -eq 0 ]
    same "$(git log --format=%s | paste -sd ' ' -)" "d c init"
}

# The first of two commits is broken; the rebase stops there, not at the second
@test "test.sh stops at the first commit that fails" {
    echo BAD >c && git add c && git commit -qm c
    echo ok >d && git add d && git commit -qm d

    run "$skill/test.sh" 2 '! grep -q BAD c'
    [ "$status" -eq 1 ]
    [[ "$output" == *"git rebase --continue"* ]]
    same "$(git log -1 --format=%s)" "c"
    [ -d .git/rebase-merge ]
}

@test "check.sh passes with only an untracked file" {
    echo new >new
    run "$skill/check.sh"
    [ "$status" -eq 0 ]
}

@test "check.sh staged passes once something is staged" {
    echo a2 >>a
    git add a
    run "$skill/check.sh" staged
    [ "$status" -eq 0 ]
}

# A PATH holding git and bash but no betterleaks
@test "scan.sh fails when betterleaks is missing and stages nothing" {
    mkdir ../bin
    ln -s "$(command -v git)" ../bin/git
    echo a2 >>a
    PATH="$PWD/../bin:/bin" run "$skill/scan.sh"
    [ "$status" -eq 1 ]
    same "$output" "betterleaks is not installed"
    same "$(git status --porcelain)" " M a"
}

# A fake betterleaks that finds nothing
@test "scan.sh stages every change, untracked and deleted included, when clean" {
    mkdir ../bin
    printf '#!/bin/sh\nexit 0\n' >../bin/betterleaks
    chmod +x ../bin/betterleaks
    echo a2 >>a
    rm b
    echo new >new
    PATH="$PWD/../bin:$PATH" run "$skill/scan.sh"
    [ "$status" -eq 0 ]
    same "$(git status --porcelain | paste -sd ' ' -)" "M  a D  b A  new"
}

@test "scan.sh staged leaves unstaged changes unstaged" {
    mkdir ../bin
    printf '#!/bin/sh\nexit 0\n' >../bin/betterleaks
    chmod +x ../bin/betterleaks
    echo b2 >>b
    git add b
    echo a2 >>a
    echo new >new
    PATH="$PWD/../bin:$PATH" run "$skill/scan.sh" staged
    [ "$status" -eq 0 ]
    same "$(git status --porcelain | paste -sd ' ' -)" " M a M  b ?? new"
}

@test "diff.sh shows staged and unstaged changes, limited to the paths given" {
    echo a2 >>a
    echo b2 >>b
    git add b
    same "$("$skill/diff.sh" | grep '^+[ab]' | paste -sd ' ' -)" "+a2 +b2"
    same "$("$skill/diff.sh" a | grep '^+[ab]' | paste -sd ' ' -)" "+a2"
    same "$("$skill/diff.sh" staged | grep '^+[ab]' | paste -sd ' ' -)" "+b2"
}

# Before the first commit there is no HEAD to diff against
@test "diff.sh shows a repo's first changes" {
    git init -q ../fresh && cd ../fresh || return 1
    echo a1 >a
    echo b1 >b
    git add -A
    same "$("$skill/diff.sh" | grep '^+[ab]' | paste -sd ' ' -)" "+a1 +b1"
    same "$("$skill/diff.sh" a | grep '^+[ab]' | paste -sd ' ' -)" "+a1"
}

# The group replaces whatever was staged before, and a deleted file is a valid path
@test "stage.sh unstages files outside the group and stages a deletion" {
    echo a2 >>a
    git add a
    rm b
    "$skill/stage.sh" b
    same "$(git status --porcelain | paste -sd ' ' -)" " M a D  b"
}

@test "commit.sh keeps a body with spaces, and adds none without one" {
    echo a2 >>a && git add a
    "$skill/commit.sh" "with body" "a reason with  two spaces"
    same "$(git log -1 --format=%b)" "a reason with  two spaces"
    echo b2 >>b && git add b
    run "$skill/commit.sh" "no body"
    same "$output" "$(git rev-parse --short HEAD) no body"
    same "$(git log -1 --format=%b)" ""
}

@test "commit.sh fails when nothing is staged" {
    echo a2 >>a
    run "$skill/commit.sh" "first"
    [ "$status" -eq 1 ]
    same "$(git log --format=%s)" "init"
}

# Both files leave a mark; only the justfile's should appear
@test "test.sh without a command prefers the justfile over the Makefile" {
    printf 'lint:\n\ttouch ../made\ntest:\n\ttrue\n' >Makefile
    printf 'lint:\n\ttouch ../justed\ntest:\n\ttrue\n' >justfile
    git add -A && git commit -qm tools

    "$skill/test.sh" 1
    [ -f ../justed ] && [ ! -f ../made ]
}

# With neither recipe there is nothing to run, so no rebase is left to abort
@test "test.sh without a command fails when the justfile or Makefile has no lint or test" {
    for file in justfile Makefile; do
        printf 'install:\n\ttrue\n' >"$file"
        git add -A && git commit -qm "$file"

        run "$skill/test.sh" 1
        [ "$status" -eq 2 ]
        same "$output" "no test command: pass one"
        [ ! -d .git/rebase-merge ]
        git rm -q "$file" && git commit -qm "remove $file"
    done
}

@test "test.sh without a command runs the only one of lint and test there is" {
    for file in justfile Makefile; do
        for recipe in lint test; do
            printf '%s:\n\techo %s %s >>../seen\n' "$recipe" "$file" "$recipe" >"$file"
            git add -A && git commit -qm "$file $recipe"
            "$skill/test.sh" 1
        done
        git rm -q "$file" && git commit -qm "remove $file"
    done
    same "$(paste -sd , ../seen)" "justfile lint,justfile test,Makefile lint,Makefile test"
}

@test "test.sh with a command ignores the justfile" {
    printf 'lint:\n\tfalse\ntest:\n\tfalse\n' >justfile
    git add justfile && git commit -qm just

    run "$skill/test.sh" 1 true
    [ "$status" -eq 0 ]
}

# The command logs the commit it runs on: each commit is tested in turn, oldest
# first, with its own tree, and an unchanged history keeps its hashes
@test "test.sh runs on each of the last n commits only, oldest first" {
    for f in c d e; do echo "$f" >"$f" && git add "$f" && git commit -qm "$f"; done
    head=$(git rev-parse HEAD)

    # shellcheck disable=SC2016 # expanded by the rebase, not here
    "$skill/test.sh" 2 'echo "$(git log -1 --format=%s):$(ls | paste -sd , -)" >>../seen'
    same "$(paste -sd ' ' ../seen)" "d:a,b,c,d e:a,b,c,d,e"
    same "$(git rev-parse HEAD)" "$head"
}

# init is the root commit, so there is no HEAD~2 to rebase onto
@test "test.sh tests a repo's first commit" {
    echo c >c && git add c && git commit -qm c
    head=$(git rev-parse HEAD)

    run "$skill/test.sh" 2 'git log -1 --format=%s >>../seen'
    [ "$status" -eq 0 ]
    same "$(paste -sd ' ' ../seen)" "init c"
    same "$(git rev-parse HEAD)" "$head"
}

# The middle commit is broken: the one after it is never tested
@test "test.sh does not test commits after the one that fails" {
    for f in c d e; do echo "$f" >"$f" && git add "$f" && git commit -qm "$f"; done

    # shellcheck disable=SC2016 # expanded by the rebase, not here
    run "$skill/test.sh" 3 'git log -1 --format=%s >>../seen; [ "$(git log -1 --format=%s)" != d ]'
    [ "$status" -eq 1 ]
    same "$(paste -sd ' ' ../seen)" "c d"
    git rebase --abort
    same "$(git log --format=%s | paste -sd ' ' -)" "e d c init"
}

# With staged, unstaged work is still around when the tests run
@test "test.sh puts unstaged changes back after testing" {
    echo c >c && git add c && git commit -qm c
    echo a2 >>a
    echo new >new

    run "$skill/test.sh" 1 true
    [ "$status" -eq 0 ]
    same "$(git status --porcelain | paste -sd ' ' -)" " M a ?? new"
}

# Fixing the failing commit and continuing finishes the rebase
@test "test.sh can be fixed with amend and continue" {
    echo BAD >c && git add c && git commit -qm c
    echo ok >d && git add d && git commit -qm d

    run "$skill/test.sh" 2 '! grep -q BAD c'
    [ "$status" -eq 1 ]
    echo ok >c && git add c && git commit -q --amend --no-edit
    GIT_EDITOR=true git rebase --continue
    same "$(git log --format=%s | paste -sd ' ' -)" "d c init"
    same "$(git show HEAD~1:c)" "ok"
    [ ! -d .git/rebase-merge ]
}

# Git prints paths from the repo root, so the scripts must read them from there
@test "stage.sh and diff.sh take paths from the root when run in a subfolder" {
    mkdir sub
    echo b2 >>b
    cd sub

    [ -n "$("$skill/diff.sh" b)" ]
    "$skill/stage.sh" b
    same "$(git diff --cached --name-only)" "b"
}

@test "stage.sh applies a whole patch when run in a subfolder" {
    mkdir sub
    echo c >sub/c
    git add sub && git commit -qm sub
    echo b2 >>b
    echo c2 >>sub/c
    "$skill/diff.sh" >../both.patch
    cd sub

    "$skill/stage.sh" "$BATS_TEST_TMPDIR/both.patch"
    same "$(git diff --cached --name-only | paste -sd ' ' -)" "b sub/c"
}

@test "test.sh finds the root Makefile when run in a subfolder" {
    printf 'test:\n\ttouch ../tested\n' >Makefile
    git add Makefile && git commit -qm make
    mkdir sub
    cd sub

    "$skill/test.sh" 1
    [ -f "$BATS_TEST_TMPDIR/tested" ]
}
