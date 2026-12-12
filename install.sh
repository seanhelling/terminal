#!/usr/bin/env bash
# Install (or update) the terminal environment: one line, from Ubuntu's stock
# bash to zsh with the full setup.
#
#   curl -fsSL https://raw.githubusercontent.com/seanhelling/terminal/main/install.sh | bash
#   curl -fsSL …/install.sh | bash -s -- --no-scripts
#
# Linux only. Steps:
#   1. clone (or update) this repo to $TERMINAL_HOME (default ~/.local/share/terminal)
#   2. prep: packages, zsh as login shell, oh-my-zsh and plugins (asks for sudo once)
#   3. termupdate: banner, theme, ~/.zshrc, ~/.zshenv; keeps choices already made
#      on this machine (defaults: sfx banner, p10k theme, cyan)
#   4. the scripts package (github.com/seanhelling/scripts), with its tools
#   5. hand the terminal over to zsh
#
# Everything is inside main(), so a download cut off part-way runs nothing.

TERMINAL_HOME="${TERMINAL_HOME:-$HOME/.local/share/terminal}"
TERMINAL_REPO="${TERMINAL_REPO:-https://github.com/seanhelling/terminal.git}"
SCRIPTS_HOME="${SCRIPTS_HOME:-$HOME/.local/share/scripts}"
SCRIPTS_REPO="${SCRIPTS_REPO:-https://github.com/seanhelling/scripts.git}"
export TERMINAL_HOME SCRIPTS_HOME
# Fail rather than prompt for credentials (stdin may be the curl pipe).
export GIT_TERMINAL_PROMPT=0

usage() {
    cat <<'EOF'
Usage: install.sh [--no-deps] [--no-scripts] [--branch B] [--scripts-branch B]

  --no-deps            Skip prep (no package installs, no login-shell change, no
                       oh-my-zsh install) and the scripts' tool installs
  --no-scripts         Don't install the scripts package
  --branch B           Install this repo from branch B instead of main
  --scripts-branch B   Install the scripts package from branch B instead of main
EOF
}

fail() {
    printf '[FAIL] %s\n' "$*" >&2
    exit 1
}

# Bring an existing checkout to branch $2 (fast-forward only). Refuses, changing
# nothing, if tracked files have local changes and a switch is needed.
update_checkout() {
    local dir="$1" want="$2" cur
    cur="$(git -C "$dir" branch --show-current)"
    if [ "$cur" != "$want" ]; then
        if [ -n "$(git -C "$dir" status --porcelain --untracked-files=no)" ]; then
            fail "cannot switch $dir to branch $want: it has local changes"
        fi
        git -C "$dir" fetch -q origin "$want" || fail "could not fetch branch $want"
        if git -C "$dir" show-ref --verify --quiet "refs/heads/$want"; then
            git -C "$dir" checkout -q "$want" || fail "could not switch to branch $want"
        else
            git -C "$dir" checkout -q -b "$want" --track "origin/$want" || fail "could not switch to branch $want"
        fi
    fi
    git -C "$dir" pull --ff-only -q || fail "could not update $dir"
}

# Clone $1 into $2 on branch $3, or bring an existing checkout there.
get_checkout() {
    local repo="$1" dir="$2" branch="$3"
    if [ -d "$dir/.git" ]; then
        update_checkout "$dir" "$branch"
    elif [ -e "$dir" ]; then
        fail "$dir exists but is not a git checkout; move it aside and re-run."
    else
        mkdir -p "$(dirname "$dir")"
        git clone -q --branch "$branch" "$repo" "$dir" || fail "could not clone $repo (branch $branch)"
    fi
}

main() {
    local run_prep=true with_scripts=true branch=main scripts_branch=main
    while [ $# -gt 0 ]; do
        case "$1" in
            --no-deps) run_prep=false ;;
            --no-scripts) with_scripts=false ;;
            --branch | --scripts-branch)
                [ $# -ge 2 ] && [ -n "$2" ] || fail "$1 needs a branch name"
                if [ "$1" = --branch ]; then branch="$2"; else scripts_branch="$2"; fi
                shift
                ;;
            -h | --help) usage; exit 0 ;;
            *) usage >&2; fail "unknown option: $1" ;;
        esac
        shift
    done

    command -v git >/dev/null 2>&1 || fail "git is required; install it and re-run."

    # 1. This repo.
    get_checkout "$TERMINAL_REPO" "$TERMINAL_HOME" "$branch"

    # 2. prep.sh was written to be sourced (it uses `return`); keep it in a
    #    subshell. If it can't finish (e.g. packages it can't install), carry on:
    #    termupdate only needs zsh and git, checked below.
    if $run_prep; then
        # shellcheck disable=SC1091
        if ! ( DEBUG=false; . "$TERMINAL_HOME/terminal/prep.sh" ) </dev/null; then
            printf '[WARN] prep did not complete (see above); continuing with the terminal files.\n' >&2
        fi
    fi

    command -v zsh >/dev/null 2>&1 || fail "zsh is required; install it (or run without --no-deps) and re-run."

    # 3. Terminal files.
    # shellcheck disable=SC2016 # expanded by zsh
    TERMINAL_NO_PULL=1 zsh -c 'source "$TERMINAL_HOME/terminal/termupdate.sh" -q' \
        || fail "termupdate failed"

    # 4. The scripts package, from its own checkout's installer.
    if $with_scripts; then
        get_checkout "$SCRIPTS_REPO" "$SCRIPTS_HOME" "$scripts_branch"
        local deps_flag=--install-deps
        $run_prep || deps_flag=--no-deps
        bash "$SCRIPTS_HOME/install.sh" --branch "$scripts_branch" "$deps_flag" \
            || fail "scripts install failed (the terminal setup is installed; re-run, or use --no-scripts)"
    fi

    printf 'Terminal setup installed in %s. Update any time with: termupdate\n' "$TERMINAL_HOME"

    # 5. Hand the terminal over to zsh. Under curl | bash our stdin is the
    #    finished pipe, so give zsh the real terminal instead.
    if [ -t 1 ] && { : </dev/tty; } 2>/dev/null; then
        printf 'Starting zsh…\n'
        # The user's session: let git ask for credentials again.
        unset GIT_TERMINAL_PROMPT
        exec zsh -l </dev/tty
    fi
    printf 'Start it now with: exec zsh\n'
}

main "$@"
