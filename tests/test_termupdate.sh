# shellcheck shell=bash
# Tests for terminal/termupdate.sh (sourced by zsh) and what it installs.

setup_checkout() {
    sandbox
    make_origin
    git clone -q "$TERMINAL_REPO" "$TERMINAL_HOME"
    mkdir -p "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
    export TERMINAL_NO_PULL=1
}

tu() {
    # shellcheck disable=SC2016 # expanded by zsh
    zsh -c 'source "$TERMINAL_HOME/terminal/termupdate.sh" "$@"' termupdate "$@"
}

line() {
    sed -n "${2}p" "$1"
}

test_default_install() {
    setup_checkout
    tu -n sfx -t seanfive -q
    assert_same_bytes "$TERMINAL_HOME/terminal/newterm/sfx.zsh" "$HOME/.newterm"
    assert_same_bytes "$TERMINAL_HOME/terminal/themes/seanfive.zsh-theme" "$HOME/.oh-my-zsh/themes/seanfive.zsh-theme"
    assert_eq 'export ZSHCOLOR="cyan"' "$(line "$HOME/.zshrc" 1)"
    assert_eq 'export ZSH_THEME="seanfive"' "$(line "$HOME/.zshrc" 2)"
    assert_eq 'export NEWTERM="sfx"' "$(line "$HOME/.zshrc" 3)"
    assert_eq "export TERMINAL_HOME=\"$TERMINAL_HOME\"" "$(line "$HOME/.zshrc" 4)"
    tail -n +7 "$HOME/.zshrc" > "$SANDBOX/body"
    assert_same_bytes "$TERMINAL_HOME/terminal/zshrc" "$SANDBOX/body"
    assert_same_bytes "$TERMINAL_HOME/terminal/zshenv" "$HOME/.zshenv"
}

test_header_timestamps() {
    setup_checkout
    tu -n sfx -q
    case "$(line "$HOME/.zshrc" 5)" in
        'export DS_UPDATE="'[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'"') ;;
        *) _fail "bad DS_UPDATE line: $(line "$HOME/.zshrc" 5)" ;;
    esac
    case "$(line "$HOME/.zshrc" 6)" in
        'export DS_FILE="'[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'"') ;;
        *) _fail "bad DS_FILE line: $(line "$HOME/.zshrc" 6)" ;;
    esac
}

test_legacy_new_prefix() {
    setup_checkout
    tu -n new/sfx -q
    assert_same_bytes "$TERMINAL_HOME/terminal/newterm/sfx.zsh" "$HOME/.newterm"
    assert_eq 'export NEWTERM="sfx"' "$(line "$HOME/.zshrc" 3)"
}

test_unknown_profile_fails() {
    setup_checkout
    printf 'keep\n' > "$HOME/.newterm"
    local rc=0
    tu -n nosuch -q >/dev/null 2>&1 || rc=$?
    [ "$rc" -ne 0 ] || _fail "expected failure for an unknown profile"
    assert_eq "keep" "$(cat "$HOME/.newterm")"
    assert_no_file "$HOME/.zshrc"
}

test_none_profile() {
    setup_checkout
    tu -n none -q
    assert_same_bytes "$TERMINAL_HOME/terminal/newterm/none.zsh" "$HOME/.newterm"
}

test_rerun_preserves_color_no_stacking() {
    setup_checkout
    tu -n sfx -c 093 -q
    tu -n sfx -q
    assert_count "$HOME/.zshrc" 'export ZSHCOLOR=' 1
    assert_eq 'export ZSHCOLOR="093"' "$(line "$HOME/.zshrc" 1)"
    assert_count "$HOME/.zshrc" 'export NEWTERM=' 1
}

test_p10k_theme() {
    setup_checkout
    tu -n sfx -t p10k -q
    assert_same_bytes "$TERMINAL_HOME/terminal/themes/.p10k.zsh" "$HOME/.p10k.zsh"
    assert_eq 'export ZSH_THEME="powerlevel10k/powerlevel10k"' "$(line "$HOME/.zshrc" 2)"
}

test_theme_alias() {
    setup_checkout
    tu -n sfx -t low -q
    assert_same_bytes "$TERMINAL_HOME/terminal/themes/seanfour-low.zsh-theme" "$HOME/.oh-my-zsh/themes/seanfour-low.zsh-theme"
    assert_eq 'export ZSH_THEME="seanfour-low"' "$(line "$HOME/.zshrc" 2)"
}

test_debug_variant() {
    setup_checkout
    tu -n sfx -z debug -q
    assert_eq 'export TERMDEBUG=true' "$(line "$HOME/.zshrc" 7)"
}

test_backups_written() {
    setup_checkout
    tu -n sfx -q
    tu -n sfx -q
    ls "$HOME"/.zsh-backup/.zshrc-*-backup >/dev/null 2>&1 || _fail "no .zshrc backup in ~/.zsh-backup"
}

test_pull_failure_changes_nothing() {
    setup_checkout
    tu -n sfx -q
    /bin/cp "$HOME/.zshrc" "$SANDBOX/zshrc.before"
    unset TERMINAL_NO_PULL
    git -C "$TERMINAL_HOME" remote set-url origin "$SANDBOX/nowhere"
    local out rc=0
    out="$(tu -n sfx -c 093 -q 2>&1)" || rc=$?
    [ "$rc" -ne 0 ] || _fail "expected failure when the pull fails"
    case "$out" in *"update failed"*) ;; *) _fail "missing 'update failed': $out" ;; esac
    assert_same_bytes "$SANDBOX/zshrc.before" "$HOME/.zshrc"
}

test_pulls_updates() {
    setup_checkout
    tu -n sfx -q
    printf '\n# upstream change\n' >> "$SANDBOX/origin/terminal/zshenv"
    origin_commit "change zshenv"
    unset TERMINAL_NO_PULL
    tu -n sfx -q
    assert_contains "$HOME/.zshenv" "# upstream change"
}

test_no_api_references() {
    local hits allowed f
    hits="$(cd "$REPO_ROOT" && grep -rl 'api.seanhelling.com' terminal tools install.sh 2>/dev/null | sort || true)"
    allowed="$(grep -v '^#' "$REPO_ROOT/tests/api-allowlist.txt" | sort)"
    for f in $hits; do
        case "$NL$allowed$NL" in *"$NL$f$NL"*) ;; *) _fail "$f still refers to api.seanhelling.com" ;; esac
    done
}

NL='
'

test_version_flag_reports_checkout() {
    setup_checkout
    tu -n sfx -q
    local fn out
    fn="$(sed -n '/^function termupdate()/,/^}/p' "$HOME/.zshrc")"
    # shellcheck disable=SC2016
    out="$(zsh -c "$fn"'
termupdate -V' 2>&1)"
    case "$out" in *"installed"*"$(git -C "$TERMINAL_HOME" rev-parse --short HEAD)"*) ;; *) _fail "-V does not show the installed commit: $out" ;; esac
    case "$out" in *"You are up to date."*) ;; *) _fail "-V did not report up to date: $out" ;; esac
}

test_remote_forwards_options_without_r() {
    setup_checkout
    mkdir -p "$SANDBOX/fakebin"
    # shellcheck disable=SC2016
    printf '#!/bin/sh\nfor a in "$@"; do printf "%%s\\n" "$a"; done > "%s/ssh-args"\n' "$SANDBOX" > "$SANDBOX/fakebin/ssh"
    chmod +x "$SANDBOX/fakebin/ssh"
    PATH="$SANDBOX/fakebin:$PATH" tu -r box1 -n sfx -c 093 -q
    local args
    args="$(cat "$SANDBOX/ssh-args")"
    case "$args" in *box1*) ;; *) _fail "host not passed to ssh: $args" ;; esac
    assert_eq "termupdate -n sfx -c 093 -q " "$(sed -n '/^termupdate$/,$p' "$SANDBOX/ssh-args" | tr '\n' ' ')" "arguments forwarded to the remote"
    case "$NL$args$NL" in *"$NL-r$NL"*) _fail "-r was forwarded to the remote: $args" ;; esac
    assert_no_file "$HOME/.zshrc"
}
