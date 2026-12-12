# shellcheck shell=bash
# terminal/prep.sh with every system command stubbed: nothing is installed or fetched.

run_prep_stubbed() {
    sandbox
    local fb="$SANDBOX/fakebin"
    mkdir -p "$fb"
    printf '#!/bin/sh\necho "ubuntu : ubuntu sudo"\n' > "$fb/groups"
    printf '#!/bin/sh\necho "ii zsh ncdu pigz git"\n' > "$fb/dpkg"
    # shellcheck disable=SC2016 # expanded by the stubs
    printf '#!/bin/sh\necho "$*" >> "%s/sudo.log"\n' "$SANDBOX" > "$fb/sudo"
    # shellcheck disable=SC2016
    printf '#!/bin/sh\necho "curl $*" >> "%s/curl.log"\necho "mkdir -p \\"\\$HOME/.oh-my-zsh/custom\\""\n' "$SANDBOX" > "$fb/curl"
    # shellcheck disable=SC2016
    printf '#!/bin/sh\necho "$*" >> "%s/git.log"\nfor last; do :; done\nmkdir -p "$last"\n' "$SANDBOX" > "$fb/git"
    chmod +x "$fb"/*
    unset ZSH_CUSTOM
    # prep greps /etc/passwd for $USER; use a name that matches nothing.
    ( PATH="$fb:$PATH" USER=test-nobody DEBUG=false; cd "$HOME" && . "$REPO_ROOT/terminal/prep.sh" ) >/dev/null 2>&1 || true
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
