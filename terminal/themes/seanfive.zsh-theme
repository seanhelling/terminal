# by Sean Helling <sean@sfx.dev>
# © 2021 Staticflux

USE_STAT="$(stat --help 2>&1 | grep -c printf)"

moveright() {
    num=${1:-1}
    for i in $(seq 1 ${num}); do
        tput cuf1
    done
}

alias ls="ls --color=auto -a"
setopt PROMPT_SUBST
unset ZLE_RPROMPT_INDENT
if [[ $USE_STAT -gt 0 ]]; then ZLE_RPROMPT_INDENT=1; fi
# uncomment to remove colors from autocompletion options
# zstyle ':completion:*' list-colors

if [ -z "$ZSHCOLOR" ] 
then
    SCOLOR="%{${fg[cyan]}%}"
    BCOLOR="%{${bg[cyan]}%}"
else
    if ! [[ $ZSHCOLOR =~ '^[0-9]+$' ]] ; then
        SCOLOR="%{${fg[$ZSHCOLOR]}%}";
        BCOLOR="%{${bg[$ZSHCOLOR]}%}";
    else
        SCOLOR="%F{${ZSHCOLOR}}";
        BCOLOR="%K{${ZSHCOLOR}}";
    fi
fi

if [[ $(which termupdate >/dev/null 2>&1) -eq 1 ]]; then
    themeupdate() {
        "curl -s --insecure https://api.seanhelling.com/sh/t/theme/seanfive > ~/.oh-my-zsh/themes/seanfive.zsh-theme"
        clear
    }
fi

release=""
case "$(uname -s)" in
    Linux*)
        if $(which lsb_release > /dev/null 2>&1); then
            ($(lsb_release -ds | grep -c "LTS" > /dev/null)) && lts_mark=" LTS" || lts_mark=""
            codename="$(lsb_release -cs)"
            distname="$(lsb_release -is)"
            if [[ $codename == 'n/a' ]]; then codename=""; else codename="/$codename"; fi
            if [[ $distname == "Ubuntu" ]]; then distname=""; else distname="$distname "; fi
            release="${distname}$(lsb_release -rs)${lts_mark:-}${codename}"
        elif [[ -f /etc/os-release ]]; then
            source /etc/os-release
            release="${ID} ${BUILD_ID:-${VERSION_ID}}"
        fi
        ;;

    Darwin*)
        release="$(sw_vers -productName) $(sw_vers -productVersion)"
        ;;
esac
if [[ -n "${release}" ]]; then release="${release} "; fi

export RELEASE="${release}"

getload() {
    echo $(uptime | awk -F'[a-z]:' '{ print $2}')
}

getme() {
    if [[ -f /usr/local/bin/grep ]]; then
         ME="$(who | grep ${TTY#*dev/} | /usr/local/bin/grep -Po '\(\K[^)]*')"
    else
         ME="$(who | grep ${TTY#*dev/} | grep -Po '\(\K[^)]*')"
    fi
    echo "${ME}"
}

getletter() {
    ME="$(getme)"
    
    # use ZSHCOLOR unless specified otherwise
    local c="%{%F{${ZSHCOLOR}%}%}"      # ZSHCOLOR
    local r="%{%f%}"                    # reset
    local d="%{%F{008%}%}"              # dark

    local t="$(echo ${TTY#*dev/} | sed -e 's/[^0-9]*//' -e 's/^0*//')"
    local m="$(echo $ME | cut -d' ' -f1)"
    if [[ -z $t ]]; then local t="0"; fi

    if [[ -n $SOURCE_ID ]]; then
        echo -e "${SOURCE_ID}"
    elif [[ -z $ME ]]; then
    # if [[ -z $ME ]]; then
        # LOCAL
        local l="α"
        echo -e "${c}${l}:${t}${r}"
    elif [[ $m =~ 10.20.* ]]; then
        # ZEROTIER
        local l="ω"
        echo -e "${c}${l}:${t}${d} [${c}${m}${d}]${r}"
    elif [[ $m =~ ^(10.*|192.168.*|172.16.*)$ ]]; then
        # LOCAL SSH
        local l="π"
        echo -e "${c}${l}:${t} ${d}[${c}${m}${d}]${r}"
    elif [[ $m =~ ^(127.*|::.*)$ ]]; then
        # SAME MACHINE
        local l="α"
        echo -e "${c}${l}:${t} ${d}<${c}${m}${d}>${r}"
    else
        # SSH
        local l="σ"
        echo -e "${c}${l}:${t} ${d}[${c}${m}${d}]${r}"
    fi
}

export SOURCE_ID="$(getletter)"

RED="%{%F{124%}%}"
GRN="%{%F{046%}%}"

CUSER="$GRN"
CROOT="$RED"
CDARK="%{%F{237%}%}"
CLIGHT="%{%F{240%}%}"
RESET="%{%f%}"

# LAN_IP="$(ip route get 8.8.8.8 | awk '{for(i=1;i<=NF;i++)if($i=="src")print $(i+1)}' | xargs)"
# WAN_IP="$(dig +short myip.opendns.com @resolver1.opendns.com)"
user='%n'
host='%m'

# user color
UCOLOR="%(!.`print -Pn $CROOT`.`print -Pn $CUSER`)"
# error color
ECOLOR="%("

NEWLINE=$'\n'

topleft="╭"
topright="╮"
bottomleft="╰"
bottomright="╯"
vertical="│"
horizontal="─"
verticalright="├"

lstat() {
    if [[ $USE_STAT -lt 1 ]]; then return; fi
    local username="$(stat --printf="%U" $PWD)"
    local groupname="$(stat --printf="%G" $PWD)"
    local octal="$(stat --printf="%04a" $PWD)"
    if [[ $username == "UNKNOWN" ]]; then local username="$(stat --printf="%u" $PWD)"; fi
    if [[ $groupname == "UNKNOWN" ]]; then local groupname="$(stat --printf="%g" $PWD)"; fi
    if [[ $username == $groupname ]]; then
        echo "${octal} ${username}."
    else
        echo "${octal} ${username}:${groupname}"
    fi
}

checkwrite() {
    # if [[ -w $PWD ]]; then highlight="034"; else highlight="124"; fi
    boldon="%{%B%}"
    boldoff="%{%b%}"
    RESET="%{%f%}"
    if [[ -w $PWD ]]; then highlight="${boldon}%{%F{034%}%}"; else highlight="${boldon}%{%F{124%}%}"; fi
    top="$(dirname $PWD)"
    base="$(basename $PWD)"
    if [[ "$top" == "$PWD" ]]; then
        echo -ne "${highlight}${PWD}${boldoff}${RESET}"
    elif [[ "$top" == "/" ]]; then
        echo -ne "${top}${highlight}${base}${boldoff}${RESET}"
    else
        echo -ne "${top}/${highlight}${base}${boldoff}${RESET}"
    fi
    # old="${GREP_COLORS}"
    # export GREP_COLORS="mt=38;5;${highlight}"
    # echo -ne "$(grep --color=always "$(basename $PWD)" <<< $PWD)\e[0m"
    # export GREP_COLORS="${old}"
}

topright() {
    ME="$(getme 2> /dev/null)"
    if [[ -z $ME ]]; then return; fi
    DNS="$(dig +short -x "${ME}" 2> /dev/null | sed -e 's/.$//')"
    if [[ -n $DNS ]]; then LOC="$DNS"; else LOC="$ME"; fi

    LOC="[ ${LOC} ] "


    # MEAS="$(echo "$LOC" | sed -r s/\x1b\[[^@-~]*[@-~]//g)"

    ## begin cursor moves
    # move to beginning of line
    echo -ne "\r"
    # calculate number of spaces left from the right edge we need to be
    spaces="$(( $(tput cols) - ${#LOC} ))"
    # move right that number of spaces
    moveright ${spaces}
    echo -ne "${CDARK}$LOC${RESET}"
}

LFORMAT=(
    '${NEWLINE}'
    '${CDARK}${topleft}${RESET} %{$UCOLOR%}${user}%{${RESET}%} ' # box drawing char / username
    '%{${SCOLOR}%}${host}%{${RESET}%} ' # hostname
    '%(0?.%F{046%}✓%{$reset_color%}.%F{124%}✗%{$reset_color%}) ' # check or x for return val
    '${CDARK}${SOURCE_ID}${RESET} ' # letter indicating location
    '${CLIGHT}$(checkwrite)${RESET} ' # directory name
    # '${NEWLINE}'
    '${CDARK}$(lstat)${RESET} $(topright)' # stat to right of dir name
    '${NEWLINE}'
    '${CDARK}${bottomleft}${horizontal}%{${RESET}%} %{${UCOLOR}%}%#%{${RESET}%}' # box drawing char and %/#
    # ' ' # this is a no-break space
)

RFORMAT=(
    '%(0?..%K{124%} %? %{$reset_color%}) '
    '${CLIGHT}[%{${RESET}%}'
    '${CDARK}${release}%{${RESET}%}'
    '%D{%H:%M:%S %Z}'
    '${CLIGHT}]%{${RESET}%}'
)

PROMPT=""; for i in ${LFORMAT[@]}; do PROMPT+="${i}" done; PROMPT+=" ";
RPROMPT=""; for i in ${RFORMAT[@]}; do RPROMPT+="${i}" done
# PROMPT='${NEWLINE}' #initial newline
# PROMPT+='`printusername` `printhostname` `get_return_up`' #line1 lside
# PROMPT+='$(space)`rightprompt`' #line1 rside
# PROMPT+='${NEWLINE}' #line1>line2
# PROMPT+=' %0~%{$reset_color%} %{${UCOLOR}%}%#%{$reset_color%}$(git_prompt_info) ' #line3 lside

# RPROMPT='`get_return_down` $INSIDE_IP '
# some notes...
# left: %{${fg[COLOR]}%}  %{${UCOLOR}%}
# right: %{$reset_color%}
# Cloud Storage for Characters: ☁️ ⪼ ⚡ ⫩ ⦁ ❖ ✓ ✗ ‽ ❯ ☢ ⇨
