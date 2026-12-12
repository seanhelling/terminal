# by Sean Helling <sean@sfx.dev>
# Staticflux
# *very* heavily modified from something else

ZSH_THEME_GIT_PROMPT_PREFIX="%{$reset_color%} %{$fg[blue]%}"
ZSH_THEME_GIT_PROMPT_SUFFIX="%{$reset_color%}"
ZSH_THEME_GIT_PROMPT_DIRTY="%{$fg[yellow]%} ☢%{$reset_color%}"
ZSH_THEME_GIT_PROMPT_CLEAN="%{$fg[green]%} ⦁%{$reset_color%}"

if [ -z "$ZSHCOLOR" ] 
then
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

function get_return_down() {
    E=$?
    if [ $E -ne 0 ]; then 
        echo "%{${bg[red]}%}$E%{$reset_color%}";
    else 
        # Uncomment below to show success codes
        echo "%{${fg[green]}%}✓%{$reset_color%}";
    fi
}
# %{${fg[$CROOT]}%}
UCOLOR="%(!.${CROOT}.${CUSER})"
NEWLINE=$'\n'

function printusername() {
    print -Pn ''
}

function printhostname() {
    print -Pn ''
}

PROMPT='${NEWLINE}' #initial newline
PROMPT+='%{${UCOLOR}%}%n%{$reset_color%} %{${SCOLOR}%}%m%{$reset_color%} %{${fg[green]}%}⦁%{$reset_color%}' #line1 lside
# PROMPT+='$(space)`rightprompt`' #line1 rside
PROMPT+='${NEWLINE}' #line1>line2
PROMPT+=' %0~%{$reset_color%} %{${UCOLOR}%}%#%{$reset_color%}$(git_prompt_info) ' #line3 lside

RPROMPT='`get_return_down` '
# some notes...
# left: %{${fg[COLOR]}%}  %{${UCOLOR}%}
# right: %{$reset_color%}
# Cloud Storage for Characters: ☁️ ⪼ ⚡ ⫩ ⦁ ❖ ✓ ✗ ‽ ❯ ☢ ⇨
