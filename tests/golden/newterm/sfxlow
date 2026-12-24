#!/bin/zsh
newtermize() {
    LC_NUMERIC=en_US
    NEWTERMTYPE="sfxlow"
    NEWTERM="sfxlow"

    user="$USER"
    host="$HOSTNAME"
    if [[ $(id -u) -eq 0 ]]; then userColor="%F{001%}";
    else userColor="%F{010%}"; fi

    if [[ -z ${ZSHCOLOR} ]]; then hostColor="%F{002}"
    else hostColor="%F{${ZSHCOLOR}%}"; fi

    center() {
        cw="${#1}"
        lw="$(( $(( $(tput cols) - ${cw} )) / 2 ))"
        printf "%${lw}s%${cw}s\n" "" "$1"
    }

    lines=(
    
"         __        __  _      ______           "
"   _____/ /_____  / /_(_)____/ __/ /_  _____ __"
"  / ___/ __/ __ \\/ __/ / ___/ /_/ / / / // |/ /"
" (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ / >  <  "
"/____/\\__/\\__-_/\\__/_/\\___/_/ /_/\\____//_/|_|  "

    )

    print -Pn "%F{004}"

    echo "" # add space before the ascii art

    for i in ${lines[@]}; do
        echo -e "   ${i}"
    done

    echo ""
    print -Pn "[0m"
}

if [[ $(tput cols) -lt 65 ]]; then exit 0;
elif [[ -f ~/.newterm.txt ]]; then
    mod="$(date -r ~/.newterm.txt "+%s")"
    if [[ $(echo "$(date "+%s") - $mod" | bc) -lt 86400 ||  -eq 0 ]]; then
        cat ~/.newterm.txt
    else
        newtermize > ~/.newterm.txt && cat ~/.newterm.txt
    fi
else
    newtermize > ~/.newterm.txt && cat ~/.newterm.txt
fi

if [[ -f $HOME/.purpose ]]; then
    print -P "%F{240}    ─────────[0m"
    <$HOME/.purpose while read line; do
        print -P "%F{240}    ${line}[0m"
    done
fi