script="$BATS_TEST_DIRNAME/../.claude/skills/improve/id.sh"

@test "id.sh prints four capital letters" {
    run "$script"
    [ "$status" -eq 0 ]
    [[ "$output" =~ ^[A-Z]{4}$ ]]
}

@test "id.sh prints a different ID each run" {
    [ "$("$script")" != "$("$script")" ] || [ "$("$script")" != "$("$script")" ]
}
