#!/usr/bin/env zsh
# termupdate: install or refresh the terminal setup from the local checkout.
#
# Sourced by zsh (`termupdate` in ~/.zshenv / ~/.zshrc, or install.sh), so it
# uses `return`, never `exit`. It pulls the checkout first, then installs
# ~/.newterm, the theme, ~/.zshrc (with a per-machine header) and ~/.zshenv.

TERMINAL_HOME="${TERMINAL_HOME:-$HOME/.local/share/terminal}"
TU_SRC="$TERMINAL_HOME/terminal"

WHITE="${fg[white]}"
RED="${fg[red]}"
YELLOW="${fg[yellow]}"
GREEN="${fg[green]}"
STATICFLUX_BLUE="%F{039}"

ERROR="[${fg[red]}FAIL${fg[white]}]"
WARN="[${fg[yellow]}WARN${fg[white]}]"
INFO="[${fg[cyan]}INFO${fg[white]}]"
SUCCESS="[${fg[green]}DONE${fg[white]}]"

PARENT="$(ps -o comm= -p "$PPID" 2>/dev/null)"
case "$-" in
    *i*) INTERACTIVE=true ;;
    *) INTERACTIVE=false ;;
esac

# Over ssh the interactive environment may not be loaded yet: take the current
# choices from ~/.zshrc's header.
if [[ $PARENT == *sshd* && -r ~/.zshrc ]]; then
    eval "$(grep -m1 '^export NEWTERM=' ~/.zshrc)"
    eval "$(grep -m1 '^export ZSHCOLOR=' ~/.zshrc)"
    eval "$(grep -m1 '^export ZSH_THEME=' ~/.zshrc)"
fi

VERSION="2.0.0"
NEWTERMNAME="${NEWTERM:-sfx}"
THEMENAME="${ZSH_THEME:-seanfive}"
ZSHRCVARIANT="standard"
NEWCOLOR=""
REMOTE=0
RUNASROOT=0
QUIET=false
VERBOSE=false
OVERRIDE=false
DO_P10K_UPDATE=false

OPTIND=1
while getopts ":c:n:t:z:r:fvqoph" opt; do
    case $opt in
        c)
            case $OPTARG in
                aws | use1) NEWCOLOR="142" ;;
                sean) NEWCOLOR="039" ;;
                purple) NEWCOLOR="093" ;;
                hetzner | use2) NEWCOLOR="198" ;;
                core) NEWCOLOR="033" ;;
                do | use4) NEWCOLOR="012" ;;
                *) NEWCOLOR="${OPTARG}" ;;
            esac
            ;;
        n) NEWTERMNAME="${OPTARG}" ;;
        t) THEMENAME="${OPTARG}" ;;
        z) ZSHRCVARIANT="${OPTARG}" ;;
        r) REMOTE=1; REMOTETARGET=$OPTARG ;;
        f) RUNASROOT=1 ;;
        o) OVERRIDE=true ;;
        p) DO_P10K_UPDATE=true ;;
        v) QUIET=false; VERBOSE=true ;;
        q) QUIET=true; VERBOSE=false ;;
        h)
            print -P "termupdate version $VERSION by ${STATICFLUX_BLUE}Staticflux%f"
            echo "usage: termupdate [options]"
            echo "Pulls the terminal repo and reinstalls your terminal files, keeping your"
            echo "current choices unless you change them. First install: run install.sh."
            echo "  -n <newterm> \tUse this login banner (profile)."
            echo "  -t <theme> \tUse this zsh theme (default, low, p10k, or a theme name)."
            echo "  -z <zshrc> \tzshrc variant: standard or debug."
            echo "  -c <color> \tHost colour (a 256-colour number, or aws, sean, purple, hetzner, core, do)."
            echo "  -r <host> \tRun termupdate on <host> over ssh, with the remaining options."
            echo "  -o \t\tInstall the p10k override."
            echo "  -p \t\tUpdate powerlevel10k from git."
            echo "  -v \t\tShow informational messages."
            echo "  -V \t\tShow the installed version (when called as the termupdate function)."
            echo "  -q \t\tQuiet: show nothing but errors. Negates -v."
            echo "  -f \t\tAllow running as root."
            return 0
            ;;
        \?) echo "$ERROR Invalid option: -$OPTARG" >&2; return 1 ;;
        :) echo "$ERROR Option -$OPTARG requires an argument." >&2; return 1 ;;
    esac
done

if [[ $REMOTE -eq 1 ]]; then
    local -a newargs
    newargs=()
    local skip=false a
    for a in "$@"; do
        if $skip; then skip=false; continue; fi
        if [[ $a == -r ]]; then skip=true; continue; fi
        [[ $a == -r* ]] && continue
        newargs+=("$a")
    done
    $QUIET || print -P "$INFO Starting remote update on ${REMOTETARGET}."
    ssh -o ConnectTimeout=2 "${REMOTETARGET}" \
        'tu="${TERMINAL_HOME:-$HOME/.local/share/terminal}/terminal/termupdate.sh"; if [ -r "$tu" ]; then exec zsh -c "source \"$tu\" \"\$@\"" termupdate "$@"; else echo "terminal setup is not installed on $(hostname); run install.sh there first" >&2; exit 1; fi' \
        termupdate "${(@q)newargs}"
    if [[ $? -eq 0 ]]; then
        print -P "$SUCCESS Completed update on ${REMOTETARGET}."
        return 0
    else
        print -P "$ERROR Update on ${REMOTETARGET} failed."
        return 1
    fi
fi

# Don't run under sudo unless forced.
if [[ $UID -eq 0 && $RUNASROOT -ne 1 && -n $SUDO_USER ]]; then
    echo "$ERROR This script should not be run as root! Use the -f flag to force the script to run."
    return 1
elif [[ $UID -eq 0 && $RUNASROOT -eq 1 ]]; then
    echo "$WARN Script is being run as root!"
    echo "$WARN Shell may not function as intended for unprivileged users."
fi

if [[ ! -d $TERMINAL_HOME/.git ]]; then
    echo "$ERROR The terminal setup is not installed at $TERMINAL_HOME; run install.sh first."
    return 1
fi

# 1. Pull first; nothing is touched if this fails.
if [[ ${TERMINAL_NO_PULL:-} != 1 ]]; then
    tu_err="$(git -C "$TERMINAL_HOME" pull --ff-only -q 2>&1)"
    if [[ $? -ne 0 ]]; then
        echo "$ERROR update failed: ${tu_err%%$'\n'*}" >&2
        return 1
    fi
fi

# 2. Resolve every choice before changing any file.
NEWTERMTYPE="${NEWTERMNAME#new/}"
NEWTERMFILE="$TU_SRC/newterm/${NEWTERMTYPE}.zsh"
if [[ ! -f $NEWTERMFILE ]]; then
    echo "$ERROR Unknown newterm profile '${NEWTERMTYPE}'. Available: ${(j:, :)${(@)${(f)$(ls "$TU_SRC/newterm" | grep '\.zsh$')}%.zsh}}" >&2
    return 1
fi

case $THEMENAME in
    '' | default) THEMENAME=seanfive ;;
    low | lw | lightweight) THEMENAME=seanfour-low ;;
    p10k | powerlevel10k | powerlevel10k/powerlevel10k) THEMENAME=p10k ;;
esac
if [[ $THEMENAME == p10k ]]; then
    THEMEFILE="$TU_SRC/themes/.p10k.zsh"
    ZSH_THEME_VALUE="powerlevel10k/powerlevel10k"
else
    THEMEFILE="$TU_SRC/themes/${THEMENAME}.zsh-theme"
    ZSH_THEME_VALUE="$THEMENAME"
fi
if [[ ! -f $THEMEFILE ]]; then
    echo "$ERROR Unknown theme '${THEMENAME}'." >&2
    return 1
fi

case $ZSHRCVARIANT in
    standard | debug) ;;
    *) echo "$ERROR Unknown zshrc variant '${ZSHRCVARIANT}' (use standard or debug)." >&2; return 1 ;;
esac

if [[ -n $NEWCOLOR ]]; then
    COLOR_STRING="export ZSHCOLOR=\"$NEWCOLOR\""
elif [[ -f ~/.zshrc ]] && COLOR_STRING="$(grep -m1 '^export ZSHCOLOR=' ~/.zshrc)"; then
    $VERBOSE && echo "$INFO Keeping the existing colour setting (${COLOR_STRING#export ZSHCOLOR=})."
else
    COLOR_STRING='export ZSHCOLOR="cyan"'
fi

# 3. Back up, then install.
STAMP="$(date +%Y%m%d-%H%M%S)"
mkdir -p ~/.zsh-backup || { echo "$ERROR Could not create ~/.zsh-backup; not continuing."; return 1; }
backup() { [[ -e $1 ]] && cp "$1" ~/.zsh-backup/"${1:t}-${STAMP}-backup" 2>/dev/null; }

backup ~/.newterm
cp "$NEWTERMFILE" ~/.newterm && chmod +x ~/.newterm || { echo "$ERROR Could not install ~/.newterm."; return 1; }
$QUIET || echo "$SUCCESS Installed newterm '${NEWTERMTYPE}'"

P10K_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
if [[ ! -d $P10K_DIR ]]; then
    $VERBOSE && echo "$INFO Installing powerlevel10k"
    if git clone -q --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"; then
        $QUIET || echo "$SUCCESS Installed powerlevel10k"
    else
        echo "$WARN Problems encountered installing powerlevel10k"
    fi
elif $DO_P10K_UPDATE; then
    if git -C "$P10K_DIR" pull -q; then
        $QUIET || echo "$SUCCESS Updated powerlevel10k"
    else
        echo "$WARN Problems encountered updating powerlevel10k"
    fi
fi

if [[ $THEMENAME == p10k ]]; then
    backup ~/.p10k.zsh
    cp "$THEMEFILE" ~/.p10k.zsh || { echo "$ERROR Could not install ~/.p10k.zsh."; return 1; }
else
    mkdir -p ~/.oh-my-zsh/themes
    backup ~/.oh-my-zsh/themes/"${THEMENAME}.zsh-theme"
    cp "$THEMEFILE" ~/.oh-my-zsh/themes/"${THEMENAME}.zsh-theme" \
        && chmod +x ~/.oh-my-zsh/themes/"${THEMENAME}.zsh-theme" \
        || { echo "$ERROR Could not install the ${THEMENAME} theme."; return 1; }
fi
$QUIET || echo "$SUCCESS Installed theme '${ZSH_THEME_VALUE}'"

if $OVERRIDE || [[ -f ~/.p10k-override ]]; then
    cp "$TU_SRC/themes/p10k-override" ~/.p10k-override
fi

DS_FILE_VALUE="$(git -C "$TERMINAL_HOME" log -1 --format=%cd --date=format:%Y%m%d-%H%M%S -- terminal/zshrc 2>/dev/null)"
backup ~/.zshrc
{
    print -r -- "$COLOR_STRING"
    print -r -- "export ZSH_THEME=\"${ZSH_THEME_VALUE}\""
    print -r -- "export NEWTERM=\"${NEWTERMTYPE}\""
    print -r -- "export TERMINAL_HOME=\"${TERMINAL_HOME}\""
    print -r -- "export DS_UPDATE=\"${STAMP}\""
    print -r -- "export DS_FILE=\"${DS_FILE_VALUE}\""
    [[ $ZSHRCVARIANT == debug ]] && print -r -- "export TERMDEBUG=true"
    cat "$TU_SRC/zshrc"
} > ~/.zshrc.termupdate && mv ~/.zshrc.termupdate ~/.zshrc || { echo "$ERROR Could not install ~/.zshrc."; return 1; }
$QUIET || echo "$SUCCESS Installed .zshrc (${ZSHRCVARIANT})"

touch ~/.hushlogin

backup ~/.zshenv
cp "$TU_SRC/zshenv" ~/.zshenv || { echo "$ERROR Could not install ~/.zshenv."; return 1; }
$QUIET || echo "$SUCCESS Installed .zshenv"

# Force the cached banner to be rebuilt.
rm -f ~/.newterm.txt

$QUIET || echo "$SUCCESS ${GREEN}Update completed successfully.${WHITE}"
if $INTERACTIVE; then
    exec zsh
fi
return 0
