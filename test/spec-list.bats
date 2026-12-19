load helpers

# Run each test in a temp dir holding one OpenSpec repo, one plain repo and a stub openspec
setup() {
    script="$BATS_TEST_DIRNAME/../.local/bin/spec-list"
    cd "$BATS_TEST_TMPDIR" || return 1
    mkdir -p src/a/openspec src/b bin
    # The stub prints a heading and the repo it ran in, like `openspec list`
    cat > bin/openspec <<'EOF'
#!/bin/sh
echo "Changes:"
echo "  $(basename "$PWD")"
EOF
    chmod +x bin/openspec
    PATH="$PWD/bin:$PATH"
}

@test "spec-list lists only the repos that use OpenSpec" {
    run "$script" src
    [ "$status" -eq 0 ]
    esc=$(printf '\033')
    same "$output" "$(printf '%s\n  a' "${esc}[1ma${esc}[0m")"
}

@test "spec-list colours task counts like the repos' hooks" {
    printf '#!/bin/sh\necho Changes:\necho "  x  0/3 tasks"\necho "  y  2/3 tasks"\necho "  z  ✓ Complete"\n' > bin/openspec
    run "$script" src
    [ "$status" -eq 0 ]
    esc=$(printf '\033')
    same "$output" "$(printf '%s\n  x  %s\n  y  %s\n  z  %s' \
        "${esc}[1ma${esc}[0m" "${esc}[90m0/3 tasks${esc}[0m" "${esc}[33m2/3 tasks${esc}[0m" "${esc}[32m✓ Complete${esc}[0m")"
}

@test "spec-list keeps openspec's message when a repo has no changes" {
    printf '#!/bin/sh\necho "No active changes found."\n' > bin/openspec
    run "$script" src
    esc=$(printf '\033')
    same "$output" "$(printf '%s\nNo active changes found.' "${esc}[1ma${esc}[0m")"
}

@test "spec-list fails on a folder that does not exist" {
    run "$script" nope
    [ "$status" -eq 1 ]
    same "$output" "error: nope does not exist"
}
