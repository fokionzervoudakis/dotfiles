load helpers

# Run each test in a clone of a repo whose master holds files a and b
setup() {
    script="$BATS_TEST_DIRNAME/../.claude/skills/improve/improve.sh"
    git init -q -b master "$BATS_TEST_TMPDIR/origin"
    cd "$BATS_TEST_TMPDIR/origin" || return 1
    echo a >a
    echo b >b
    git add -A
    git -c user.name=test -c user.email=test@example.com commit -qm init
    git clone -q "$BATS_TEST_TMPDIR/origin" "$BATS_TEST_TMPDIR/clone"
    cd "$BATS_TEST_TMPDIR/clone" || return 1
    git config user.name test
    git config user.email test@example.com
    master=$(git rev-parse --short HEAD)
}

@test "improve.sh stamp prints the master commit on master" {
    run "$script" stamp a
    [ "$status" -eq 0 ]
    same "$output" "$master"
}

@test "improve.sh stamp prints the master commit on a branch that left the files alone" {
    git switch -qc topic
    echo b2 >>b
    git commit -qam "change b"

    run "$script" stamp a
    [ "$status" -eq 0 ]
    same "$output" "$master"
}

@test "improve.sh stamp fails on a branch that changed the files" {
    git switch -qc topic
    echo a2 >>a
    git commit -qam "change a"

    run "$script" stamp a
    [ "$status" -eq 1 ]
    same "$output" "the files differ from origin's default branch; log this after the branch merges"
}
