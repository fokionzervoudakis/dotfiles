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

# stop would copy a leftover stash over the current work
@test "commit.sh check fails when a commit-rest stash is left over" {
    echo a2 >>a
    git stash push -q -m commit-rest
    echo b2 >>b
    run "$script" check
    [ "$status" -eq 1 ]
    same "$output" "a commit-rest stash is left from an earlier run: pop or drop it first"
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
# the bottom hunk of a plus a new file; nothing should be left over or stashed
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
    same "$(git stash list)" ""
}

# Adjacent lines: stash pop would conflict here
@test "commit.sh commits part of a file changed on adjacent lines" {
    sed -i.bak 's/^1$/1x/' a && rm a.bak
    "$script" diff a >../top.patch
    sed -i.bak 's/^2$/2x/' a && rm a.bak

    "$script" stage ../top.patch
    "$script" commit "first"

    same "$(git show HEAD:a | head -2 | paste -sd ' ' -)" "1x 2"
    same "$(head -2 a | paste -sd ' ' -)" "1x 2x"
    same "$(git status --porcelain)" " M a"
    same "$(git stash list)" ""
}

@test "commit.sh brings back the rest when the commit fails" {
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
    same "$(git stash list)" ""
}

@test "commit.sh stop brings back the rest without committing" {
    echo b2 >>b
    echo a2 >>a
    "$script" stage b
    "$script" stop

    same "$(git log --format=%s)" "init"
    same "$(git status --porcelain | paste -sd ' ' -)" " M a M  b"
    same "$(git stash list)" ""
}
