# shellcheck shell=bash
# Shared helpers for tests. Sourced by tests/run before each test file.
# Must stay compatible with bash 3.2.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REAL_HOME="${REAL_HOME:-$HOME}"

_fail() {
    echo "ASSERT FAILED: $*" >&2
    return 1
}

# Fresh temp dir with a space in its path; HOME and TERMINAL_HOME point inside.
sandbox() {
    local tmp="${TMPDIR:-/tmp}"
    SANDBOX="$(mktemp -d "${tmp%/}/terminal test.XXXXXX")"
    export SANDBOX
    trap '_sandbox_cleanup' EXIT
    export HOME="$SANDBOX/home dir"
    mkdir -p "$HOME"
    if [ "$HOME" = "$REAL_HOME" ]; then
        echo "refusing to run: sandbox HOME equals the real HOME" >&2
        exit 99
    fi
    export TERMINAL_HOME="$HOME/.local/share/terminal"
    unset TERMINAL_NO_PULL
    # The terminal setup exports these into the developer's own shell; they must
    # not steer the code under test (or point it at the real ~/.oh-my-zsh).
    unset NEWTERM ZSH_THEME ZSHCOLOR ZSH_CUSTOM ZSH TERMDEBUG
    # Keep the user's git config (signing, hooks, default branch) out of tests.
    export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
    export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
    export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid
    # Commands that change the real system (packages, login shell) are logged
    # and fail. prep.sh reaches them on a Linux host; a test that wants them to
    # succeed puts its own stub earlier on PATH.
    mkdir -p "$SANDBOX/guard-bin"
    local c
    for c in sudo chsh usermod; do
        # shellcheck disable=SC2016 # expanded when the stub runs
        printf '#!/bin/sh\necho "%s $*" >> "%s/system-calls.log"\nexit 1\n' "$c" "$SANDBOX" > "$SANDBOX/guard-bin/$c"
        chmod +x "$SANDBOX/guard-bin/$c"
    done
    export PATH="$SANDBOX/guard-bin:$PATH"
}

_sandbox_cleanup() {
    case "$SANDBOX" in
        */"terminal test."*) rm -rf "$SANDBOX" ;;
    esac
}

# Copy the repo's working tree (uncommitted work included) into a fresh git
# repo and point TERMINAL_REPO at it.
make_origin() {
    local o="$SANDBOX/origin"
    mkdir -p "$o"
    (cd "$REPO_ROOT" && tar --exclude=.git --exclude=.superpowers -cf - .) | (cd "$o" && tar -xf -)
    git -C "$o" init -q -b main
    git -C "$o" add -A
    git -C "$o" commit -q -m "origin"
    export TERMINAL_REPO="$o"
}

origin_commit() {
    git -C "$SANDBOX/origin" add -A
    git -C "$SANDBOX/origin" commit -q -m "$1"
}

assert_eq() {
    [ "$1" = "$2" ] || _fail "${3:-assert_eq}: expected [$1] got [$2]"
}

assert_file() {
    [ -f "$1" ] || _fail "missing file: $1"
}

assert_no_file() {
    if [ -e "$1" ] || [ -L "$1" ]; then _fail "unexpected file: $1"; fi
}

assert_link_to() {
    [ -L "$1" ] || { _fail "not a symlink: $1"; return 1; }
    local target
    target="$(readlink "$1")"
    [ "$target" = "$2" ] || _fail "link $1 points to [$target], expected [$2]"
}

assert_same_bytes() {
    cmp -s "$1" "$2" || _fail "contents differ: $1 vs $2"
}

assert_contains() {
    grep -qF -- "$2" "$1" || _fail "$1 does not contain [$2]"
}

assert_not_contains() {
    if grep -qF -- "$2" "$1"; then _fail "$1 contains [$2]"; fi
}

assert_count() {
    local n
    n="$(grep -cF -- "$2" "$1" || true)"
    [ "$n" = "$3" ] || _fail "$1: [$2] occurs $n times, expected $3"
}

# A stand-in for the scripts repo: its install.sh only records its arguments.
make_scripts_origin() {
    local o="$SANDBOX/scripts-origin"
    mkdir -p "$o"
    # shellcheck disable=SC2016 # expanded when the stub runs
    printf '#!/bin/sh\necho "$*" >> "%s/scripts-install.log"\n' "$SANDBOX" > "$o/install.sh"
    git -C "$o" init -q -b main
    git -C "$o" add -A
    git -C "$o" commit -q -m "scripts stand-in"
    export SCRIPTS_REPO="$o" SCRIPTS_HOME="$HOME/.local/share/scripts"
}
