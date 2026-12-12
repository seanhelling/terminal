# shellcheck shell=bash
# Tests for install.sh.

setup_install() {
    sandbox
    make_origin
    make_scripts_origin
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

test_scripts_installed_by_default() {
    setup_install
    bash "$REPO_ROOT/install.sh" >/dev/null 2>&1 || true
    assert_eq "--branch main --install-deps" "$(cat "$SANDBOX/scripts-install.log")"
}

test_no_scripts_flag() {
    setup_install
    bash "$REPO_ROOT/install.sh" --no-deps --no-scripts >/dev/null
    assert_no_file "$SANDBOX/scripts-install.log"
    assert_no_file "$SCRIPTS_HOME"
    assert_eq "terminal" "$(ls "$HOME/.local/share")"
}

test_scripts_branch_and_no_deps_passed() {
    setup_install
    git -C "$SANDBOX/scripts-origin" switch -q -c x
    git -C "$SANDBOX/scripts-origin" commit -q --allow-empty -m "branch x"
    git -C "$SANDBOX/scripts-origin" switch -q main
    bash "$REPO_ROOT/install.sh" --no-deps --scripts-branch x >/dev/null
    assert_eq "--branch x --no-deps" "$(cat "$SANDBOX/scripts-install.log")"
    assert_eq x "$(git -C "$SCRIPTS_HOME" branch --show-current)"
}

test_scripts_failure_fails_install() {
    setup_install
    printf '#!/bin/sh\nexit 3\n' > "$SANDBOX/scripts-origin/install.sh"
    git -C "$SANDBOX/scripts-origin" commit -q -am "failing installer"
    local out rc=0
    out="$(bash "$REPO_ROOT/install.sh" --no-deps 2>&1)" || rc=$?
    [ "$rc" -ne 0 ] || _fail "expected failure when the scripts install fails"
    case "$out" in *"scripts install failed"*) ;; *) _fail "unclear message: $out" ;; esac
    assert_file "$HOME/.zshrc"
}

make_terminal_feature_branch() {
    git -C "$SANDBOX/origin" switch -q -c feature
    printf 'feature\n' > "$SANDBOX/origin/feature-marker"
    origin_commit "feature marker"
    git -C "$SANDBOX/origin" switch -q main
}

test_branch_option_clones_branch() {
    setup_install
    make_terminal_feature_branch
    bash "$REPO_ROOT/install.sh" --no-deps --no-scripts --branch feature >/dev/null
    assert_eq feature "$(git -C "$TERMINAL_HOME" branch --show-current)"
    assert_file "$TERMINAL_HOME/feature-marker"
}

test_branch_switches_existing_checkout() {
    setup_install
    make_terminal_feature_branch
    bash "$REPO_ROOT/install.sh" --no-deps --no-scripts >/dev/null
    bash "$REPO_ROOT/install.sh" --no-deps --no-scripts --branch feature >/dev/null
    assert_eq feature "$(git -C "$TERMINAL_HOME" branch --show-current)"
}

test_branch_switch_refuses_dirty_checkout() {
    setup_install
    make_terminal_feature_branch
    bash "$REPO_ROOT/install.sh" --no-deps --no-scripts >/dev/null
    printf '\n# local edit\n' >> "$TERMINAL_HOME/terminal/zshenv"
    local out rc=0
    out="$(bash "$REPO_ROOT/install.sh" --no-deps --no-scripts --branch feature 2>&1)" || rc=$?
    [ "$rc" -ne 0 ] || _fail "expected failure switching a dirty checkout"
    case "$out" in *"local changes"*) ;; *) _fail "unclear message: $out" ;; esac
    assert_eq main "$(git -C "$TERMINAL_HOME" branch --show-current)"
    assert_contains "$TERMINAL_HOME/terminal/zshenv" "# local edit"
}

test_no_exec_without_terminal() {
    setup_install
    local out
    out="$(bash "$REPO_ROOT/install.sh" --no-deps </dev/null 2>&1)"
    case "$out" in *"exec zsh"*) ;; *) _fail "no hint to start zsh: $out" ;; esac
    case "$out" in *"Starting zsh"*|*"/dev/tty"*) _fail "tried to hand over to zsh without a terminal: $out" ;; esac
}

# The zsh that install.sh hands the terminal to is the user's session: it must
# not inherit the installer's own settings (git would refuse to ask for
# credentials there).
test_handoff_zsh_does_not_inherit_installer_env() {
    setup_install
    local real_zsh
    real_zsh="$(command -v zsh)"
    mkdir -p "$SANDBOX/zshbin"
    # A login zsh (the hand-off) records its environment; other zsh runs are real.
    cat > "$SANDBOX/zshbin/zsh" <<SH
#!/bin/sh
if [ "\$1" = -l ]; then env > "$SANDBOX/handoff.env"; exit 0; fi
exec "$real_zsh" "\$@"
SH
    chmod +x "$SANDBOX/zshbin/zsh"
    local cmd
    cmd="$(printf 'PATH=%q bash %q --no-deps' "$SANDBOX/zshbin:$PATH" "$REPO_ROOT/install.sh")"
    # Run under a pseudo-terminal so the installer hands over (macOS or util-linux script).
    if script --version >/dev/null 2>&1; then
        script -qec "$cmd" /dev/null >/dev/null 2>&1 </dev/null || true
    else
        script -q /dev/null bash -c "$cmd" >/dev/null 2>&1 </dev/null || true
    fi
    assert_file "$SANDBOX/handoff.env"
    if grep -q '^GIT_TERMINAL_PROMPT=' "$SANDBOX/handoff.env"; then
        _fail "the user's zsh inherited GIT_TERMINAL_PROMPT"
    fi
}
