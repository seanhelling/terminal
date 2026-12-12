#!/usr/bin/env zsh
# termupdate: install or refresh the terminal setup from the local checkout.
#
# Sourced by zsh (`termupdate` in ~/.zshenv / ~/.zshrc, or install.sh). Everything
# runs inside an anonymous function with local variables, so nothing is left in
# the calling shell. It pulls the checkout first, then installs ~/.newterm, the
# theme, ~/.zshrc (with a per-machine header) and ~/.zshenv.

() {
    emulate -L zsh

    local self="$1"; shift
    local -a orig_args; orig_args=("$@")

    local tu_home="${TERMINAL_HOME:-$HOME/.local/share/terminal}"
    local tu_src="$tu_home/terminal"

    local WHITE="${fg[white]}" GREEN="${fg[green]}" STATICFLUX_BLUE="%F{039}"
    local ERROR="[${fg[red]}FAIL${fg[white]}]"
    local WARN="[${fg[yellow]}WARN${fg[white]}]"
    local INFO="[${fg[cyan]}INFO${fg[white]}]"
    local SUCCESS="[${fg[green]}DONE${fg[white]}]"

    local INTERACTIVE=false
    [[ -o interactive ]] && INTERACTIVE=true

    # Value of `export NAME="value"` in ~/.zshrc's header, if any.
    local hdr_line MATCH MBEGIN MEND
    local -a match mbegin mend
    local -A saved
    if [[ -r ~/.zshrc ]]; then
        for hdr_line in "${(@f)$(grep -E '^export (NEWTERM|ZSH_THEME|ZSHCOLOR)=' ~/.zshrc)}"; do
            [[ $hdr_line =~ '^export ([A-Z_]+)="?([^"]*)"?$' ]] && [[ -z ${saved[$match[1]]} ]] && saved[$match[1]]="$match[2]"
        done
    fi

    local VERSION="2.1.0"
    # Current choices: the environment (an interactive shell has them from the
    # header), else ~/.zshrc's header (non-interactive shells, ssh), else defaults.
    local NEWTERMNAME="${NEWTERM:-${saved[NEWTERM]:-sfx}}"
    local THEMENAME="${ZSH_THEME:-${saved[ZSH_THEME]:-p10k}}"
    local ZSHRCVARIANT="standard"
    local NEWCOLOR="" REMOTETARGET=""
    local REMOTE=false RUNASROOT=false QUIET=false VERBOSE=false OVERRIDE=false DO_P10K_UPDATE=false
    local opt OPTARG OPTIND=1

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
                    *) NEWCOLOR="$OPTARG" ;;
                esac
                ;;
            n) NEWTERMNAME="$OPTARG" ;;
            t) THEMENAME="$OPTARG" ;;
            z) ZSHRCVARIANT="$OPTARG" ;;
            r) REMOTE=true; REMOTETARGET="$OPTARG" ;;
            f) RUNASROOT=true ;;
            o) OVERRIDE=true ;;
            p) DO_P10K_UPDATE=true ;;
            v) QUIET=false; VERBOSE=true ;;
            q) QUIET=true; VERBOSE=false ;;
            h)
                print -P "termupdate version $VERSION by ${STATICFLUX_BLUE}Staticflux%f"
                print -r -- "usage: termupdate [options]"
                print -r -- "Pulls the terminal repo and reinstalls your terminal files, keeping your"
                print -r -- "current choices unless you change them. First install: run install.sh."
                print -r -- "  -n <newterm>   Use this login banner (profile)."
                print -r -- "  -t <theme>     Use this zsh theme (default, low, p10k, or a theme name)."
                print -r -- "  -z <zshrc>     zshrc variant: standard or debug."
                print -r -- "  -c <color>     Host colour (a 256-colour number, or aws, sean, purple, hetzner, core, do)."
                print -r -- "  -r <host>      Run termupdate on <host> over ssh, with the remaining options."
                print -r -- "  -o             Install the p10k override."
                print -r -- "  -p             Update powerlevel10k from git."
                print -r -- "  -v             Show informational messages."
                print -r -- "  -V             Show the installed version (when called as the termupdate function)."
                print -r -- "  -q             Quiet: show nothing but errors. Negates -v."
                print -r -- "  -f             Allow running as root."
                return 0
                ;;
            \?) print -r -- "$ERROR Invalid option: -$OPTARG" >&2; return 1 ;;
            :) print -r -- "$ERROR Option -$OPTARG requires an argument." >&2; return 1 ;;
        esac
    done

    if $REMOTE; then
        # Forward every option except -r <host> to the remote machine's own checkout.
        local -a fwd; fwd=()
        local a skip=false
        for a in "${orig_args[@]}"; do
            if $skip; then skip=false; continue; fi
            case $a in
                -r) skip=true; continue ;;
                -r*) continue ;;
            esac
            fwd+=("$a")
        done
        # ssh joins its arguments into one command line for the remote shell, so
        # build that line ourselves with every piece quoted.
        local script='tu="${TERMINAL_HOME:-$HOME/.local/share/terminal}/terminal/termupdate.sh"; if [ -r "$tu" ]; then exec zsh -c "source \"\$0\" \"\$@\"" "$tu" "$@"; else echo "terminal setup is not installed on $(hostname); run install.sh there first" >&2; exit 1; fi'
        $QUIET || print -r -- "$INFO Starting remote update on ${REMOTETARGET}."
        if ssh -o ConnectTimeout=2 "$REMOTETARGET" "sh -c ${(qq)script} termupdate ${(j: :)${(@qq)fwd}}"; then
            $QUIET || print -r -- "$SUCCESS Completed update on ${REMOTETARGET}."
            return 0
        else
            print -r -- "$ERROR Update on ${REMOTETARGET} failed." >&2
            return 1
        fi
    fi

    # Don't run under sudo unless forced.
    if [[ $UID -eq 0 ]] && ! $RUNASROOT && [[ -n $SUDO_USER ]]; then
        print -r -- "$ERROR This script should not be run as root! Use the -f flag to force the script to run."
        return 1
    elif [[ $UID -eq 0 ]] && $RUNASROOT; then
        print -r -- "$WARN Script is being run as root!"
        print -r -- "$WARN Shell may not function as intended for unprivileged users."
    fi

    if [[ ! -d $tu_home/.git ]]; then
        print -r -- "$ERROR The terminal setup is not installed at $tu_home; run install.sh first." >&2
        return 1
    fi

    # 1. Pull first; nothing is touched if this fails. If the pull brought a new
    #    version of this script, run that one instead of the copy already in memory.
    if [[ ${TERMINAL_NO_PULL:-} != 1 ]]; then
        local before after tu_err
        before="$(git -C "$tu_home" rev-parse HEAD 2>/dev/null)"
        if ! tu_err="$(GIT_TERMINAL_PROMPT=0 git -C "$tu_home" pull --ff-only -q 2>&1)"; then
            print -r -- "$ERROR update failed: ${tu_err%%$'\n'*}" >&2
            return 1
        fi
        after="$(git -C "$tu_home" rev-parse HEAD 2>/dev/null)"
        if [[ $before != $after && -r $tu_src/termupdate.sh ]]; then
            local TERMINAL_NO_PULL=1
            source "$tu_src/termupdate.sh" "${orig_args[@]}"
            return $?
        fi
    fi

    # 2. Resolve every choice before changing any file.
    local NEWTERMTYPE="${NEWTERMNAME#new/}"
    local NEWTERMFILE="$tu_src/newterm/${NEWTERMTYPE}.zsh"
    if [[ ! -f $NEWTERMFILE ]]; then
        local -a profiles; profiles=("$tu_src"/newterm/*.zsh(N:t:r))
        print -r -- "$ERROR Unknown newterm profile '${NEWTERMTYPE}'. Available: ${(j:, :)profiles}" >&2
        return 1
    fi

    case $THEMENAME in
        '' | default) THEMENAME=seanfive ;;
        low | lw | lightweight) THEMENAME=seanfour-low ;;
        p10k | powerlevel10k | powerlevel10k/powerlevel10k) THEMENAME=p10k ;;
    esac
    local THEMEFILE ZSH_THEME_VALUE
    if [[ $THEMENAME == p10k ]]; then
        THEMEFILE="$tu_src/themes/.p10k.zsh"
        ZSH_THEME_VALUE="powerlevel10k/powerlevel10k"
    else
        THEMEFILE="$tu_src/themes/${THEMENAME}.zsh-theme"
        ZSH_THEME_VALUE="$THEMENAME"
    fi
    if [[ ! -f $THEMEFILE ]]; then
        print -r -- "$ERROR Unknown theme '${THEMENAME}'." >&2
        return 1
    fi

    case $ZSHRCVARIANT in
        standard | debug) ;;
        *) print -r -- "$ERROR Unknown zshrc variant '${ZSHRCVARIANT}' (use standard or debug)." >&2; return 1 ;;
    esac

    local COLOR_VALUE
    if [[ -n $NEWCOLOR ]]; then
        COLOR_VALUE="$NEWCOLOR"
    elif [[ -n ${saved[ZSHCOLOR]} ]]; then
        COLOR_VALUE="${saved[ZSHCOLOR]}"
        $VERBOSE && print -r -- "$INFO Keeping the existing colour setting (${COLOR_VALUE})."
    else
        COLOR_VALUE="cyan"
    fi

    # Save virt-what while sudo is available, without ever prompting; the banner
    # falls back to this when it can't run sudo itself.
    local virt
    if virt="$(sudo -n virt-what 2>/dev/null)"; then
        mkdir -p ~/.cache/terminal \
            && print -r -- "$virt" > ~/.cache/terminal/virt-what.tmp \
            && mv ~/.cache/terminal/virt-what.tmp ~/.cache/terminal/virt-what
    fi

    # 3. Back up, then install.
    local STAMP; STAMP="$(date +%Y%m%d-%H%M%S)"
    mkdir -p ~/.zsh-backup || { print -r -- "$ERROR Could not create ~/.zsh-backup; not continuing."; return 1; }
    local f dest n
    for f in ~/.newterm ~/.zshrc ~/.zshenv ~/.p10k.zsh ~/.oh-my-zsh/themes/"${THEMENAME}.zsh-theme"; do
        [[ -e $f ]] || continue
        # Never overwrite an earlier backup (two runs within the same second).
        dest=~/.zsh-backup/"${f:t}-${STAMP}-backup"; n=1
        while [[ -e $dest ]]; do
            n=$((n + 1)); dest=~/.zsh-backup/"${f:t}-${STAMP}-${n}-backup"
        done
        cp "$f" "$dest" 2>/dev/null
    done

    cp "$NEWTERMFILE" ~/.newterm && chmod +x ~/.newterm || { print -r -- "$ERROR Could not install ~/.newterm."; return 1; }
    $QUIET || print -r -- "$SUCCESS Installed newterm '${NEWTERMTYPE}'"

    local P10K_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
    if [[ ! -d $P10K_DIR ]]; then
        $VERBOSE && print -r -- "$INFO Installing powerlevel10k"
        if git clone -q --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"; then
            $QUIET || print -r -- "$SUCCESS Installed powerlevel10k"
        else
            print -r -- "$WARN Problems encountered installing powerlevel10k"
        fi
    elif $DO_P10K_UPDATE; then
        if git -C "$P10K_DIR" pull -q; then
            $QUIET || print -r -- "$SUCCESS Updated powerlevel10k"
        else
            print -r -- "$WARN Problems encountered updating powerlevel10k"
        fi
    fi

    if [[ $THEMENAME == p10k ]]; then
        cp "$THEMEFILE" ~/.p10k.zsh || { print -r -- "$ERROR Could not install ~/.p10k.zsh."; return 1; }
    else
        mkdir -p ~/.oh-my-zsh/themes
        { cp "$THEMEFILE" ~/.oh-my-zsh/themes/"${THEMENAME}.zsh-theme" \
            && chmod +x ~/.oh-my-zsh/themes/"${THEMENAME}.zsh-theme" } \
            || { print -r -- "$ERROR Could not install the ${THEMENAME} theme."; return 1; }
    fi
    $QUIET || print -r -- "$SUCCESS Installed theme '${ZSH_THEME_VALUE}'"

    if $OVERRIDE || [[ -f ~/.p10k-override ]]; then
        cp "$tu_src/themes/p10k-override" ~/.p10k-override
    fi

    local DS_FILE_VALUE
    DS_FILE_VALUE="$(git -C "$tu_home" log -1 --format=%cd --date=format:%Y%m%d-%H%M%S -- terminal/zshrc 2>/dev/null)"
    {
        # (qqq): double-quoted, with " \ $ ` escaped, so any value reads back as-is.
        print -r -- "export ZSHCOLOR=${(qqq)COLOR_VALUE}"
        print -r -- "export ZSH_THEME=${(qqq)ZSH_THEME_VALUE}"
        print -r -- "export NEWTERM=${(qqq)NEWTERMTYPE}"
        print -r -- "export TERMINAL_HOME=${(qqq)tu_home}"
        print -r -- "export DS_UPDATE=${(qqq)STAMP}"
        print -r -- "export DS_FILE=${(qqq)DS_FILE_VALUE}"
        [[ $ZSHRCVARIANT == debug ]] && print -r -- "export TERMDEBUG=true"
        cat "$tu_src/zshrc"
    } > ~/.zshrc.termupdate && mv ~/.zshrc.termupdate ~/.zshrc || { print -r -- "$ERROR Could not install ~/.zshrc."; return 1; }
    $QUIET || print -r -- "$SUCCESS Installed .zshrc (${ZSHRCVARIANT})"

    touch ~/.hushlogin

    # A non-default install location must be known to every zsh (termupdate from
    # ~/.zshenv, ssh commands), not only to interactive shells reading ~/.zshrc.
    if [[ $tu_home != $HOME/.local/share/terminal ]]; then
        { print -r -- "export TERMINAL_HOME=${(qqq)tu_home}"; cat "$tu_src/zshenv"; } > ~/.zshenv
    else
        cp "$tu_src/zshenv" ~/.zshenv
    fi || { print -r -- "$ERROR Could not install ~/.zshenv."; return 1; }
    $QUIET || print -r -- "$SUCCESS Installed .zshenv"

    # Force the cached banner to be rebuilt.
    rm -f ~/.newterm.txt

    # Leaving debug mode: don't hand TERMDEBUG on to the new shell.
    [[ $ZSHRCVARIANT == standard ]] && unset TERMDEBUG

    $QUIET || print -r -- "$SUCCESS ${GREEN}Update completed successfully.${WHITE}"
    if $INTERACTIVE; then
        exec zsh
    fi
    return 0
} "${(%):-%x}" "$@"
