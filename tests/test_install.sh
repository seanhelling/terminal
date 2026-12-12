# shellcheck shell=bash
# Tests for install.sh.

setup_install() {
    sandbox
    make_origin
    mkdir -p "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
}

test_fresh_install() {
    setup_install
    bash "$REPO_ROOT/install.sh" --no-deps
    [ -d "$TERMINAL_HOME/.git" ] || _fail "no checkout at $TERMINAL_HOME"
    assert_same_bytes "$TERMINAL_HOME/terminal/newterm/sfx.zsh" "$HOME/.newterm"
    assert_file "$HOME/.zshrc"
    assert_file "$HOME/.zshenv"
    assert_eq 'export ZSH_THEME="powerlevel10k/powerlevel10k"' "$(sed -n 2p "$HOME/.zshrc")"
}

test_works_when_piped() {
    setup_install
    bash -s -- --no-deps < "$REPO_ROOT/install.sh"
    assert_file "$HOME/.newterm"
}

test_does_not_install_scripts() {
    setup_install
    bash "$REPO_ROOT/install.sh" --no-deps
    if [ -d "$HOME/.bin" ]; then
        [ -z "$(find "$HOME/.bin" -type l)" ] || _fail "install.sh created links in ~/.bin"
    fi
    assert_eq "terminal" "$(ls "$HOME/.local/share")"
}

test_rerun_is_idempotent() {
    setup_install
    bash "$REPO_ROOT/install.sh" --no-deps
    bash "$REPO_ROOT/install.sh" --no-deps
    assert_count "$HOME/.zshrc" 'export NEWTERM=' 1
    assert_count "$HOME/.zshrc" 'export ZSHCOLOR=' 1
}

test_refuses_non_git_dir() {
    setup_install
    mkdir -p "$TERMINAL_HOME"
    printf 'keep\n' > "$TERMINAL_HOME/keep.txt"
    local out rc=0
    out="$(bash "$REPO_ROOT/install.sh" --no-deps 2>&1)" || rc=$?
    [ "$rc" -ne 0 ] || _fail "expected failure when TERMINAL_HOME is not a checkout"
    case "$out" in *"not a git checkout"*) ;; *) _fail "unexpected message: $out" ;; esac
    assert_file "$TERMINAL_HOME/keep.txt"
}

test_prep_failure_warns_and_continues() {
    setup_install
    # Simulate a Linux user without sudo whose optional packages are missing:
    # prep.sh reports "FATAL: Missing required packages" and returns 1.
    mkdir -p "$SANDBOX/fakebin"
    # shellcheck disable=SC2016 # expanded by the fake, not here
    printf '#!/bin/sh\necho "$USER : users"\n' > "$SANDBOX/fakebin/groups"
    printf '#!/bin/sh\nexit 0\n' > "$SANDBOX/fakebin/dpkg"
    chmod +x "$SANDBOX/fakebin/groups" "$SANDBOX/fakebin/dpkg"
    local out rc=0
    out="$(PATH="$SANDBOX/fakebin:$PATH" bash "$REPO_ROOT/install.sh" 2>&1)" || rc=$?
    [ "$rc" -eq 0 ] || _fail "install aborted after prep failed: $out"
    case "$out" in *WARN*prep*) ;; *) _fail "no warning about prep: $out" ;; esac
    assert_file "$HOME/.newterm"
}

test_rerun_install_keeps_choices() {
    setup_install
    bash "$REPO_ROOT/install.sh" --no-deps
    # shellcheck disable=SC2016
    TERMINAL_NO_PULL=1 zsh -c 'source "$TERMINAL_HOME/terminal/termupdate.sh" -n aws -t low -q'
    bash "$REPO_ROOT/install.sh" --no-deps
    assert_eq 'export ZSH_THEME="seanfour-low"' "$(sed -n 2p "$HOME/.zshrc")"
    assert_eq 'export NEWTERM="aws"' "$(sed -n 3p "$HOME/.zshrc")"
}

test_truncated_download_runs_nothing() {
    setup_install
    # A download cut off right after the clone step must not run that step.
    local n
    n="$(grep -n 'git clone' "$REPO_ROOT/install.sh" | head -n 1 | cut -d: -f1)"
    head -n "$((n + 1))" "$REPO_ROOT/install.sh" | bash -s -- --no-deps >/dev/null 2>&1 || true
    assert_no_file "$TERMINAL_HOME"
}
