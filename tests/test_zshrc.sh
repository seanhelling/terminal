# shellcheck shell=bash
# terminal/zshrc is a plain file. Every difference from what the API served
# (tests/golden/zshrc-standard) must be recorded in tests/golden/zshrc.expected-diff.

ZSHRC="$REPO_ROOT/terminal/zshrc"

test_parses() {
    zsh -n "$ZSHRC"
}

test_no_php() {
    assert_file "$ZSHRC"
    assert_not_contains "$ZSHRC" '<?php'
    assert_not_contains "$ZSHRC" '{$'
}

test_diff_is_expected() {
    local actual expected
    actual="$(diff "$REPO_ROOT/tests/golden/zshrc-standard" "$ZSHRC" | grep '^[<>]' || true)"
    expected="$(cat "$REPO_ROOT/tests/golden/zshrc.expected-diff")"
    assert_eq "$expected" "$actual" "zshrc differs from the served file in unrecorded ways"
}

test_debug_off_by_default() {
    assert_contains "$ZSHRC" 'DEBUG=false'
    assert_contains "$ZSHRC" 'TERMDEBUG == true'
}
