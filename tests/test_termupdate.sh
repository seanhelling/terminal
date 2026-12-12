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

# A fake ssh that behaves like the real one: options and host are dropped, the
# remaining arguments are joined with spaces into ONE command line, and that
# line is run by the remote user's shell in a fresh environment.
make_fake_ssh() {
    REMOTE_HOME="$SANDBOX/remote home"
    mkdir -p "$REMOTE_HOME/.oh-my-zsh/custom/themes/powerlevel10k" "$SANDBOX/fakebin"
    cat > "$SANDBOX/fakebin/ssh" <<EOF
#!/bin/sh
while [ \$# -gt 0 ]; do
    case "\$1" in
        -o) shift 2 ;;
        --) shift; break ;;
        -*) shift ;;
        *) break ;;
    esac
done
shift   # the host
exec env -i HOME="$REMOTE_HOME" PATH="$PATH" TERMINAL_NO_PULL=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 sh -c "\$*"
EOF
    chmod +x "$SANDBOX/fakebin/ssh"
}

test_remote_runs_remote_checkout_with_options() {
    setup_checkout
    make_fake_ssh
    git clone -q "$TERMINAL_REPO" "$REMOTE_HOME/.local/share/terminal"
    PATH="$SANDBOX/fakebin:$PATH" tu -r box1 -n aws -c 093 -q
    assert_eq 'export ZSHCOLOR="093"' "$(line "$REMOTE_HOME/.zshrc" 1)"
    assert_eq 'export NEWTERM="aws"' "$(line "$REMOTE_HOME/.zshrc" 3)"
    assert_no_file "$HOME/.zshrc"
}

test_remote_without_checkout_fails() {
    setup_checkout
    make_fake_ssh
    local out rc=0
    out="$(PATH="$SANDBOX/fakebin:$PATH" tu -r box1 -n sfx -q 2>&1)" || rc=$?
    [ "$rc" -ne 0 ] || _fail "expected failure when the remote has no checkout"
    case "$out" in *"not installed"*) ;; *) _fail "unclear message: $out" ;; esac
}

# termupdate is sourced into the user's shell: a run that stops early must not
# leave variables or functions behind.
leak_check() {
    # shellcheck disable=SC2016
    zsh -c '
        before_p=(${(k)parameters}) before_f=(${(k)functions})
        source "$TERMINAL_HOME/terminal/termupdate.sh" "$@" >/dev/null 2>&1
        new=(${${(k)parameters}:|before_p} ${${(k)functions}:|before_f})
        new=(${new:#(before_p|before_f)})
        print -r -- "${(j: :)new}"
    ' leak "$@"
}

test_failed_run_leaves_no_globals() {
    setup_checkout
    tu -n sfx -q   # so ~/.zshrc exists and its header is parsed
    assert_eq "" "$(leak_check -n nosuch -q)" "names left behind by a failed run"
    assert_eq "" "$(leak_check -z bogus -q)" "names left behind by a bad variant"
    assert_eq "" "$(leak_check -h)" "names left behind by -h"
}

test_runs_updated_copy_after_pull() {
    setup_checkout
    tu -n sfx -q
    # shellcheck disable=SC2016 # written into the script, expanded when it runs
    printf '\n: > "$HOME/.updated-copy-ran"\n' >> "$SANDBOX/origin/terminal/termupdate.sh"
    origin_commit "termupdate change"
    unset TERMINAL_NO_PULL
    tu -n sfx -q
    assert_file "$HOME/.updated-copy-ran"
}

test_keeps_choices_when_env_is_empty() {
    setup_checkout
    tu -n aws -t low -q
    # A non-interactive shell (install.sh, zshenv's termupdate) has none of the
    # header's variables: the choices must come from ~/.zshrc.
    tu -q
    assert_eq 'export ZSH_THEME="seanfour-low"' "$(line "$HOME/.zshrc" 2)"
    assert_eq 'export NEWTERM="aws"' "$(line "$HOME/.zshrc" 3)"
}

test_standard_clears_termdebug() {
    setup_checkout
    local out
    # shellcheck disable=SC2016
    out="$(TERMDEBUG=true zsh -c 'source "$TERMINAL_HOME/terminal/termupdate.sh" -n sfx -z standard -q; print -r -- "${TERMDEBUG-unset}"')"
    assert_eq "unset" "$out" "TERMDEBUG after switching back to standard"
}

setup_custom_home() {
    # $1: install directory name, created under the sandbox HOME
    sandbox
    make_origin
    export TERMINAL_HOME="$HOME/$1"
    git clone -q "$TERMINAL_REPO" "$TERMINAL_HOME"
    mkdir -p "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
    export TERMINAL_NO_PULL=1
}

test_header_survives_odd_install_path() {
    # shellcheck disable=SC2016 # a literal $ in the directory name is the point
    setup_custom_home 'odd $dir "q"'
    tu -n sfx -q
    local got
    # shellcheck disable=SC2016
    got="$(head -n 6 "$HOME/.zshrc" | zsh -c 'eval "$(cat)"; print -r -- "$TERMINAL_HOME"')"
    assert_eq "$TERMINAL_HOME" "$got" "TERMINAL_HOME read back from the header"
}

test_custom_home_known_to_new_shells() {
    setup_custom_home "custom place"
    tu -n sfx -q
    local got
    # shellcheck disable=SC2016
    got="$(env -i HOME="$HOME" "$(command -v zsh)" -c 'print -r -- "$TERMINAL_HOME"')"
    assert_eq "$TERMINAL_HOME" "$got" "TERMINAL_HOME in a fresh non-interactive zsh"
}

test_backups_in_same_second_kept() {
    setup_checkout
    mkdir -p "$SANDBOX/fakebin"
    printf '#!/bin/sh\necho 20261212-120000\n' > "$SANDBOX/fakebin/date"
    chmod +x "$SANDBOX/fakebin/date"
    PATH="$SANDBOX/fakebin:$PATH" tu -n sfx -q
    PATH="$SANDBOX/fakebin:$PATH" tu -n aws -q
    PATH="$SANDBOX/fakebin:$PATH" tu -n sfx -q
    assert_eq 2 "$(find "$HOME/.zsh-backup" -name '.zshrc-*' | wc -l | tr -d ' ')" "number of .zshrc backups"
}

test_default_theme_is_p10k() {
    setup_checkout
    tu -q
    assert_eq 'export ZSH_THEME="powerlevel10k/powerlevel10k"' "$(line "$HOME/.zshrc" 2)"
    assert_same_bytes "$TERMINAL_HOME/terminal/themes/.p10k.zsh" "$HOME/.p10k.zsh"
}

stub_sudo() {
    # $1: what the stub does for `sudo -n virt-what`: "print <value>" or "fail"
    mkdir -p "$SANDBOX/sudobin"
    # shellcheck disable=SC2016 # $1/$2 belong to the stub script
    case "$1" in
        print) printf '#!/bin/sh\n[ "$1 $2" = "-n virt-what" ] && { echo %s; exit 0; }\nexit 1\n' "$2" > "$SANDBOX/sudobin/sudo" ;;
        fail) printf '#!/bin/sh\necho "sudo: a password is required" >&2\nexit 1\n' > "$SANDBOX/sudobin/sudo" ;;
    esac
    chmod +x "$SANDBOX/sudobin/sudo"
}

test_saves_virt_what_when_sudo_available() {
    setup_checkout
    stub_sudo print kvm
    PATH="$SANDBOX/sudobin:$PATH" tu -q
    assert_eq kvm "$(cat "$HOME/.cache/terminal/virt-what")"
}

test_keeps_saved_virt_what_when_sudo_unavailable() {
    setup_checkout
    mkdir -p "$HOME/.cache/terminal"
    printf 'kvm\n' > "$HOME/.cache/terminal/virt-what"
    stub_sudo fail
    local out
    out="$(PATH="$SANDBOX/sudobin:$PATH" tu -q 2>&1)"
    assert_eq kvm "$(cat "$HOME/.cache/terminal/virt-what")"
    case "$out" in *"password is required"*) _fail "sudo error leaked into the output: $out" ;; esac
}

test_default_theme_alias_is_p10k() {
    setup_checkout
    tu -t default -q
    assert_eq 'export ZSH_THEME="powerlevel10k/powerlevel10k"' "$(line "$HOME/.zshrc" 2)"
    assert_same_bytes "$TERMINAL_HOME/terminal/themes/.p10k.zsh" "$HOME/.p10k.zsh"
}
