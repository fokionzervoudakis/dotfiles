load helpers

# As in a hook run from a worktree, GIT_DIR names the real repo; here, a decoy
@test "tests that load the helpers leave the repo in GIT_DIR alone" {
    cd "$BATS_TEST_TMPDIR" || return 1
    git init -q decoy
    mkdir new
    # shellcheck disable=SC2016 # expanded by the inner bash, not here
    GIT_DIR="$PWD/decoy/.git" bash -c '. "$1" && cd new && git init -q && git config user.name decoyed' \
        bash "$BATS_TEST_DIRNAME/helpers.bash"
    same "$(git -C new config --local user.name)" decoyed
    same "$(git -C decoy config --local user.name)" ""
}
