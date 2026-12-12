# by Sean Helling <sean@sfx.dev>
# Staticflux Inc.
# *very* heavily modified from something else

ZSH_THEME_GIT_PROMPT_PREFIX="%{$reset_color%} %{$fg[blue]%}"
ZSH_THEME_GIT_PROMPT_SUFFIX="%{$reset_color%}"
ZSH_THEME_GIT_PROMPT_DIRTY="%{$fg[yellow]%} ☢%{$reset_color%}"
ZSH_THEME_GIT_PROMPT_CLEAN="%{$fg[green]%} ⦁%{$reset_color%}"
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=0'
alias ls="ls --color=auto -a"

if [ -z "$ZSHCOLOR" ]; then
    SCOLOR="%{${fg[cyan]}%}"
else
    numeric='^[0-9]+$'
    if ! [[ $ZSHCOLOR =~ $numeric ]] ; then
        SCOLOR="%{${fg[$ZSHCOLOR]}%}";
    else
        SCOLOR="%F{$ZSHCOLOR}";
    fi
fi

CUSER="%F{046}"
CROOT="%F{124}"

# release=$(/usr/bin/lsb_release -sc | cut -c1)
local release=$(/usr/bin/lsb_release -sr)"/"$(/usr/bin/lsb_release -sc)
local this_arch=$(uname -m)

function get_ip() {
    OUTSIDE_IP=$(dig +short myip.opendns.com @resolver1.opendns.com)
    INSIDE_IP=$(ip route get 8.8.8.8 | awk '{for(i=1;i<=NF;i++)if($i=="src")print $(i+1)}')
}

get_ip


function get_return_up() {
    if [[ $1 -ne 0 ]]; then 
        echo "%{${fg[red]}%}⦁%{$reset_color%}";
    else 
        echo "%{${fg[green]}%}⦁%{$reset_color%}";
    fi
}

function get_return_down() {
    if [[ $1 -ne 0 ]]; then 
        echo "%{${bg[red]}%}$1%{$reset_color%}";
    else 
        # Uncomment below to show success codes
        echo "%{${fg[green]}%}✓%{$reset_color%}";
    fi
}
# %{${fg[$CROOT]}%}
UCOLOR="%(!.`print -Pn ${CROOT}`.`print -Pn ${CUSER}`)"
NEWLINE=$'\n'

function unix_time() {
    date +%s
}

function dayofweek() {
    dow=$(date +%w)
    case "$dow" in
        1) echo 'M';;
        2) echo 'T';;
        3) echo 'W';;
        4) echo 'R';;
        5) echo 'F';;
        6) echo 'S';;
        0) echo 'U';;
        *) echo '‽';;
    esac
}

function onwireless() {}

function printssid() {
    iwgetid -r
}

function printusername() {
    print -Pn '%{${UCOLOR}%}%n%{$reset_color%}'
}

function printhostname() {
    print -Pn '%{${SCOLOR}%}%m%{$reset_color%}'
}

function leftlength() {
    A=$(print -Pn '%n %m .')
    echo ${#A}
}

function datecode() {
    echo $(curl -s https://sfx.dev/tools/dc/\?raw)
}

function rightprompt() {
    print -Pn "${release} [${this_arch}] ${SYSTYPE} `sudotest` | `dayofweek` $(date +"%Y-%m-%d/%H:%M.%S %Z") "
}

function getrightprompt() {
    # length=${#$(echo -n "${release} [${this_arch}] ${SYSTYPE} `sudotest` | `dayofweek` $(date +"%Y-%m-%d/%H:%M.%S %Z") ")}
    length=${#$(rightprompt)}
    echo -n $length
}

function space() {
    print -Pn "${(l,COLUMNS-1-$(leftlength)-${#$(rightprompt)},)}"
}

function sudotest() {
    if [[ $UID -eq 0 ]]; then echo "#"; return; fi
    sudo -n true &> /dev/null
    case $? in
        1 ) echo "U";;
        0 ) echo "S";;
        * ) echo "‽";;
    esac
}

PROMPT='' # start with an empty string so we don't break stuff later if we comment out lines
PROMPT+='${NEWLINE}' #initial newline
PROMPT+='`printusername` `printhostname` `get_return_up $?`' #line1 lside
PROMPT+='$(space)`rightprompt`' #line1 rside
PROMPT+='${NEWLINE}' #line1>line2
PROMPT+=' %0~%{$reset_color%} %{${UCOLOR}%}%#%{$reset_color%}$(git_prompt_info) ' #line3 lside
PROMPT+='%{$reset_color%}'

RPROMPT='`get_return_down $?` $INSIDE_IP %{${SCOLOR}%}⇨%{$reset_color%} $OUTSIDE_IP '
RPROMPT+='%{$reset_color%}'
# some notes...
# left: %{${fg[COLOR]}%}  %{${UCOLOR}%}
# right: %{$reset_color%}
# Cloud Storage for Characters: ☁️ ⪼ ⚡ ⫩ ⦁ ❖ ✓ ✗ ‽ ❯ ☢ ⇨
