# shellcheck shell=bash
# Tests for the test sandbox itself: the suite must never change the real system.

test_sandbox_stubs_system_commands() {
    sandbox
    local c rc
    for c in sudo chsh usermod; do
        case "$(command -v "$c")" in
            "$SANDBOX"/*) ;;
            *) _fail "$c resolves outside the sandbox: $(command -v "$c")" ;;
        esac
        rc=0; "$c" -s /bin/zsh someone >/dev/null 2>&1 || rc=$?
        [ "$rc" -ne 0 ] || _fail "stub $c reported success"
    done
    assert_eq "sudo -s /bin/zsh someone
chsh -s /bin/zsh someone
usermod -s /bin/zsh someone" "$(cat "$SANDBOX/system-calls.log")"
}
