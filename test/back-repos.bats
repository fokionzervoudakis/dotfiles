load helpers

# Run each test in a temp dir holding one repo with a commit and an empty dest
setup() {
    script="$BATS_TEST_DIRNAME/../.local/bin/back-repos"
    cd "$BATS_TEST_TMPDIR" || return 1
    mkdir src dest
    git init -q src/a
    git -C src/a commit -q --allow-empty -m init
}

@test "back-repos writes a bundle that verifies" {
    run "$script" src "$PWD/dest"
    [ "$status" -eq 0 ]
    git -C src/a bundle verify -q "$PWD/dest/a.bundle"
}

# git -C runs inside each repo, so a relative dest once resolved there
@test "back-repos accepts a relative dest" {
    run "$script" src dest
    [ "$status" -eq 0 ]
    [ -f dest/a.bundle ]
}

@test "back-repos refuses a missing dest" {
    run "$script" src nope
    [ "$status" -eq 1 ]
    same "$output" "error: nope does not exist (stick not mounted?)"
}

@test "back-repos refuses a source with no repos" {
    run "$script" nope dest
    [ "$status" -eq 1 ]
    same "$output" "error: no repos in nope"
}
