#!/usr/bin/env bash
# Install (or update) the terminal setup.
#
#   curl -fsSL https://raw.githubusercontent.com/seanhelling/terminal/main/install.sh | bash
#   curl -fsSL …/install.sh | bash -s -- --no-deps
#
# Linux only. Clones the repo to $TERMINAL_HOME (default ~/.local/share/terminal),
# runs prep (packages, login shell, oh-my-zsh) and then termupdate, which keeps
# the banner/theme/colour already chosen on this machine (defaults: sfx,
# seanfive, cyan). It does not install the scripts package; see the README.
#
# Everything is inside main(), so a download cut off part-way runs nothing.

TERMINAL_HOME="${TERMINAL_HOME:-$HOME/.local/share/terminal}"
TERMINAL_REPO="${TERMINAL_REPO:-https://github.com/seanhelling/terminal.git}"
export TERMINAL_HOME
# Fail rather than prompt for credentials (stdin may be the curl pipe).
export GIT_TERMINAL_PROMPT=0

usage() {
    cat <<'EOF'
Usage: install.sh [--no-deps]

  --no-deps   Skip prep: no package installs, no login-shell change, no oh-my-zsh install
EOF
}

fail() {
    printf '[FAIL] %s\n' "$*" >&2
    exit 1
}

main() {
run_prep=true
while [ $# -gt 0 ]; do
    case "$1" in
        --no-deps) run_prep=false ;;
        -h | --help) usage; exit 0 ;;
        *) usage >&2; fail "unknown option: $1" ;;
    esac
    shift
done

command -v git >/dev/null 2>&1 || fail "git is required; install it and re-run."

if [ -d "$TERMINAL_HOME/.git" ]; then
    git -C "$TERMINAL_HOME" pull --ff-only -q || fail "could not update $TERMINAL_HOME"
elif [ -e "$TERMINAL_HOME" ]; then
    fail "$TERMINAL_HOME exists but is not a git checkout; move it aside and re-run."
else
    mkdir -p "$(dirname "$TERMINAL_HOME")"
    git clone -q "$TERMINAL_REPO" "$TERMINAL_HOME" || fail "could not clone $TERMINAL_REPO"
fi

if $run_prep; then
    # prep.sh was written to be sourced (it uses `return`); keep it in a subshell.
    # shellcheck disable=SC1091
    # It reports missing packages it cannot install and returns non-zero; as
    # before, carry on: termupdate only needs zsh and git, checked below.
    if ! ( DEBUG=false; . "$TERMINAL_HOME/terminal/prep.sh" ) </dev/null; then
        printf '[WARN] prep did not complete (see above); continuing with the terminal files.\n' >&2
    fi
fi

command -v zsh >/dev/null 2>&1 || fail "zsh is required; install it (or run without --no-deps) and re-run."

# shellcheck disable=SC2016 # expanded by zsh
TERMINAL_NO_PULL=1 zsh -c 'source "$TERMINAL_HOME/terminal/termupdate.sh" -q' \
    || fail "termupdate failed"

cat <<EOF
Terminal setup installed in $TERMINAL_HOME.
Start it now with:   exec zsh
Update any time with: termupdate

Optional: the scripts package (installed separately):
    curl -fsSL https://raw.githubusercontent.com/seanhelling/scripts/main/install.sh | bash
EOF
}

main "$@"
