# shellcheck shell=bash
# terminal/prep.sh with every system command stubbed: nothing is installed or fetched.

run_prep_stubbed() {
    # $1: "installed" (dpkg reports the packages present) or "missing"
    # $2: "no-zsh" to run with a PATH that has no zsh
    sandbox
    local fb="$SANDBOX/fakebin" path_dirs t
    mkdir -p "$fb"
    printf '#!/bin/sh\necho "ubuntu : ubuntu sudo"\n' > "$fb/groups"
    if [ "${1:-installed}" = missing ]; then
        printf '#!/bin/sh\nexit 0\n' > "$fb/dpkg"
    else
        printf '#!/bin/sh\necho "ii zsh ncdu pigz git"\n' > "$fb/dpkg"
    fi
    # shellcheck disable=SC2016 # expanded by the stubs
    printf '#!/bin/sh\necho "$*" >> "%s/sudo.log"\n' "$SANDBOX" > "$fb/sudo"
    # shellcheck disable=SC2016
    printf '#!/bin/sh\necho "curl $*" >> "%s/curl.log"\necho "mkdir -p \\"\\$HOME/.oh-my-zsh/custom\\""\n' "$SANDBOX" > "$fb/curl"
    # shellcheck disable=SC2016
    printf '#!/bin/sh\necho "$*" >> "%s/git.log"\nfor last; do :; done\nmkdir -p "$last"\n' "$SANDBOX" > "$fb/git"
    chmod +x "$fb"/*
    unset ZSH_CUSTOM
    path_dirs="$fb:$PATH"
    if [ "${2:-}" = no-zsh ]; then
        mkdir -p "$SANDBOX/minbin"
        for t in cat grep cut which mkdir sh; do ln -s "$(command -v "$t")" "$SANDBOX/minbin/$t"; done
        path_dirs="$fb:$SANDBOX/minbin"
    fi
    # prep greps /etc/passwd for $USER; use a name that matches nothing.
    PREP_RC=0
    ( PATH="$path_dirs" USER=test-nobody DEBUG=false; cd "$HOME" && . "$REPO_ROOT/terminal/prep.sh" ) > "$SANDBOX/prep.out" 2>&1 || PREP_RC=$?
}

test_prep_clones_plugin_into_custom_plugins() {
    run_prep_stubbed
    assert_file "$SANDBOX/git.log"
    case "$(cat "$SANDBOX/git.log")" in
        *"/.oh-my-zsh/custom/plugins/zsh-256color") ;;
        *) _fail "zsh-256color cloned to the wrong place: $(cat "$SANDBOX/git.log")" ;;
    esac
    assert_no_file "$HOME/zsh-256color"
}

test_prep_fetches_ohmyzsh_with_fail_flags() {
    run_prep_stubbed
    assert_contains "$SANDBOX/curl.log" "curl -fsSL "
}

test_prep_updates_package_lists_before_installing() {
    run_prep_stubbed missing
    local log
    log="$(cat "$SANDBOX/sudo.log")"
    case "$log" in *"apt-get update"*"apt-get"*"install"*) ;; *) _fail "no apt-get update before install: $log" ;; esac
}

test_prep_never_sets_shell_without_zsh() {
    run_prep_stubbed installed no-zsh
    if grep -q usermod "$SANDBOX/sudo.log" 2>/dev/null; then
        _fail "changed the login shell with no zsh: $(cat "$SANDBOX/sudo.log")"
    fi
    [ "$PREP_RC" -ne 0 ] || _fail "prep should fail when zsh is missing"
    assert_contains "$SANDBOX/prep.out" "zsh"
}
