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
    assert_eq 'export ZSH_THEME="seanfive"' "$(sed -n 2p "$HOME/.zshrc")"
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
