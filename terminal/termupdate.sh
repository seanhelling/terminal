#!/usr/bin/env zsh

WHITE="${fg[white]}"
RED="${fg[red]}"
YELLOW="${fg[yellow]}"
CYAN="${fg[cyan]}"
BLUE="${fg[blue]}"
GREEN="${fg[green]}"
STATICFLUX_BLUE="%F{039}"

ERROR="[${fg[red]}FAIL${fg[white]}]"
WARN="[${fg[yellow]}WARN${fg[white]}]"
INFO="[${fg[cyan]}INFO${fg[white]}]"
SUCCESS="[${fg[green]}DONE${fg[white]}]"

PARENT="$(ps h -o comm -p "$PPID")"
case "$-" in
*i*)  INTERACTIVE=true ;;
*)  INTERACTIVE=false ;;
esac

if [[ $PARENT == "sshd" ]]; then
    $(cat ~/.zshrc | grep -m1 NEWTERM | sed -e 's/"//g')
    $(cat ~/.zshrc | grep -m1 ZSHCOLOR | sed -e 's/"//g')
    $(cat ~/.zshrc | grep -m1 ZSH_THEME | sed -e 's/"//g')
fi

SERVER_URL="https://api.seanhelling.com/shell/terminal"
SERVER_DOMAIN="$(awk -F/ '{print $3}' <<< "$SERVER_URL")"
# default parameters
if [[ -n $NEWTERM ]];
    then NEWTERMURL="${SERVER_URL}/newterm/${NEWTERM}"
    else NEWTERMURL="${SERVER_URL}/newterm/new/sfx"
fi
if [[ -n $ZSH_THEME ]];
    then THEMEURL="${SERVER_URL}/theme/${ZSH_THEME}"
    else THEMEURL="${SERVER_URL}/theme/seanfive"
fi
ZSHRCURL="${SERVER_URL}/zshrc"
ZSHENVURL="${SERVER_URL}/zshenv"

VERSION="1.1.2"
OPTIND=1
QUIET=false
VERBOSE=false
OVERRIDE=false
DO_P10K_UPDATE=false
while getopts ":c:n:t:z:r:fvqoph" opt; do
  case $opt in
    c)
      case $OPTARG in
        aws | use1      ) NEWCOLOR="142" ;;
        sean            ) NEWCOLOR="039" ;;
        purple          ) NEWCOLOR="093" ;;
        hetzner | use2  ) NEWCOLOR="198" ;;
        core            ) NEWCOLOR="033" ;;
        do | use4       ) NEWCOLOR="012" ;;
        *               ) NEWCOLOR="${OPTARG}" >&2 ;;
      esac
      ;;
    n)
      NEWTERMNAME="${OPTARG}" >&2
      NEWTERMURL="${SERVER_URL}/newterm/${OPTARG}" >&2
      ;;
    t)
      THEMENAME="${OPTARG}" >&2
      THEMEURL="${SERVER_URL}/theme/${OPTARG}" >&2
      ;;
    z)
      ZSHRCURL="${SERVER_URL}/zshrc/${OPTARG}" >&2
      ;;
    r)
      REMOTE=1
      REMOTETARGET=$OPTARG
      ;;
    f)
      RUNASROOT=1
      ;;
    o)
      OVERRIDE=true
      ;;
    p)
      DO_P10K_UPDATE=true
      ;;
    v)
      QUIET=false
      VERBOSE=true
      ;;
    q)
      QUIET=true
      VERBOSE=false
      ;;
    h)
      print -P "termupdate version $VERSION by ${STATICFLUX_BLUE}Staticflux${C_RESET}"
      echo "usage:"
      echo "This script is not intended for initial installs. For that, use %U${SERVER_URL}/install%u"
      echo "It will update your terminal with the existing settings, unless you specify parameters."
      echo "  -n <newterm> \tDownload and install the specified .newterm file."
      echo "  -t <theme> \tDownload and install the specified theme file."
      echo "  -z <zshrc> \tDownload and install the specified .zshrc file."
      echo "  -o \t\tInstall override for p10k."
      echo "  -p \t\tUpdate p10k from git."
      echo "  -v \t\tShow informational messages."
      echo "  -V \t\tPrint information on the currently installed .zshrc version."
      echo "  -q \t\tQuiet mode - show nothing but errors. Negates -v."
      echo "  -f \t\tForce the script to run under suboptimal or dangerous conditions."
      return 0
      ;;
    \?)
      echo "$ERROR Invalid option: -$OPTARG" >&2
      return 1
      ;;
    :)
      echo "$ERROR Option -$OPTARG requires an argument." >&2
      return 1
      ;;
  esac
done

NEWTERMFILENAME="$(echo ${NEWTERMURL} | sed 's/.*\///')"
NEWTERMDOMAIN="$(echo ${NEWTERMURL} | grep -oP "^http(s)?:\/\/\K([a-zA-Z0-9.]*)(?=\/)")"
NEWTERMTYPE="${NEWTERMNAME:-${NEWTERM}}"
# NEWTERMTYPE=$(echo ${NEWTERMURL} | rev | cut -d'/' -f 1 | rev)
THEMEFILENAME="$(echo ${THEMEURL} | sed 's/.*\///').zsh-theme"
THEMEDOMAIN="$(echo ${THEMEURL} | grep -oP "^http(s)?:\/\/\K([a-zA-Z0-9.]*)(?=\/)")"
THEMEFILENAMESIMPLE="$(echo ${THEMEFILENAME} | sed 's/\..*//')"
ZSHRCFILENAME="$(echo ${ZSHRCURL} | sed 's/.*n=//')"
ZSHRCDOMAIN="$(echo ${ZSHRCURL} | grep -oP "^http(s)?:\/\/\K([a-zA-Z0-9.]*)(?=\/)")"

if [[ $THEMEFILENAMESIMPLE == "powerlevel10k" || $THEMEFILENAMESIMPLE == "p10k" ]]; then
  THEMENAME="p10k"
  THEMEFILENAMESIMPLE="powerlevel10k/powerlevel10k"
fi

if $VERBOSE; then
  for item in NEWTERMFILENAME NEWTERMDOMAIN NEWTERMTYPE THEMEFILENAME THEMEDOMAIN THEMEFILENAMESIMPLE ZSHRCFILENAME ZSHRCDOMAIN; do
  printf "%21s: %s\n" "${item}" "${(P)item}"
  done
fi

ZSHRCURL="${ZSHRCURL}&newterm=${NEWTERMTYPE}"

if [[ $REMOTE -eq 1 ]]; then
    newvars=$(echo $* | sed -e "s/-r ${REMOTETARGET}//" | sed -e 's/  / /')
    # echo $newvars
    if [[ !$QUIET ]]; then
        print -P "$INFO Starting remote update on ${REMOTETARGET}."
    fi
    ssh -o ConnectTimeout=2 ${REMOTETARGET} 'exec <(curl -s ${SERVER_URL}/update)' $newvars
    if [[ $? -eq 0 ]]; then
        print -P "$DONE Successfully completed update on ${REMOTETARGET}."
    else
        print -P "$FAIL Update on ${REMOTETARGET} failed."
    fi
    return
fi

# don't run under sudo
# check for: EID root, no override flag (-f), no sudo user
# the last check confirms we're not actually logged in as root
if [[ $UID -eq 0 && $RUNASROOT -ne 1 && -n $SUDO_USER ]]; then
    echo "$ERROR This script should not be run as root! Use the -f flag to force the script to run."
    return 1
elif [[ $UID -eq 0 && $RUNASROOT -eq 1 ]]; then
    echo "$WARN Script is being run as root!"
    echo "$WARN Shell may not function as intended for unprivileged users."
fi

if [[ -d ~/.zsh-backup ]]; then
    $VERBOSE && echo "$INFO Found directory $(readlink -f ~/.zsh-backup)"
else
    echo "$WARN Directory $(readlink -f ~/.zsh-backup) does not exist."
    mkdir -p ~/.zsh-backup 2>/dev/null
    if [[ $? -ne 0 ]]; then
        echo "$ERROR Could not create directory $(readlink -f ~/.zsh-backup). Unable to create backups. returning..."
        return 1
    fi
fi
$VERBOSE && echo "$INFO Backing up .newterm to $(readlink -f ~/.zsh-backup/)/"
cp ~/.newterm ~/.zsh-backup/.newterm-`date +"%Y%m%d-%H%M%S"`-backup &>/dev/null
if [[ $? -ne 0 ]]; then
    echo "$WARN$YELLOW Backup failed:$WHITE .newterm"
fi
$VERBOSE && echo "$INFO Installing $NEWTERMFILENAME from $SERVER_DOMAIN"
curl -Lsfo ~/.newterm $NEWTERMURL
if [[ $? -eq 0 && -s ~/.newterm ]]; then
    [[ !$QUIET ]] && echo "$SUCCESS Installed .newterm $NEWTERMTYPE from $NEWTERMDOMAIN"
    chmod +x ~/.newterm
else
    echo "$ERROR Failed to get $NEWTERMFILENAME from $NEWTERMURL!"
    return 1
fi

if [[ -e ~/.oh-my-zsh/themes/$THEMEFILENAME ]]; then
  $VERBOSE && echo "$INFO Backing up $THEMEFILENAME to $(readlink -f ~/.zsh-backup/)/"
  cp ~/.oh-my-zsh/themes/$THEMEFILENAME ~/.zsh-backup/$THEMEFILENAME-`date +"%Y%m%d-%H%M%S"`-backup &>/dev/null
  if [[ $? -ne 0 ]]; then
      echo "$WARN$YELLOW Backup failed:$WHITE $THEMEFILENAME"
  fi
fi

if [[ ! -d ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k ]]; then
  $VERBOSE && echo "$INFO Installing p10k"
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k
  if [[ $? -eq 0 ]]; then
    echo "$SUCCESS Installed powerlevel10k"
  else
    echo "$WARN Problems encountered during installation of p10k"
  fi
  
elif [[ -d ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k ]] && $DO_P10K_UPDATE; then
  local gitstatus="$(git -C ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k pull)"
  $VERBOSE && echo "$INFO Updating p10k"
  if [[ $gitstatus != 'Already up to date.' && $? -eq 0 ]]; then
    echo "$SUCCESS Updated powerlevel10k"
  elif [[ $gitstatus == 'Already up to date.' ]]; then
    $VERBOSE && echo "$INFO p10k was already up to date"
  else
    echo "$WARN Problems encountered updating p10k"
  fi
fi


if [[ $THEMENAME == 'p10k' || $THEMENAME == 'powerlevel10k' ]]; then
  $VERBOSE && echo "$INFO Installing powerlevel10k from $SERVER_DOMAIN"
  curl -Lsfo ~/.p10k.zsh $THEMEURL
  THEMEFILENAMESIMPLE="powerlevel10k/powerlevel10k"
else
  $VERBOSE && echo "$INFO Installing $THEMEFILENAME from $SERVER_DOMAIN"
  mkdir --parents ~/.oh-my-zsh/themes/ &> /dev/null
  curl -Lsfo ~/.oh-my-zsh/themes/$THEMEFILENAME $THEMEURL
  if [[ $? -eq 0 && -s ~/.oh-my-zsh/themes/$THEMEFILENAME ]]; then
    [[ !$QUIET ]] && echo "$SUCCESS Installed theme $THEMEFILENAMESIMPLE from $THEMEDOMAIN"
    chmod +x ~/.oh-my-zsh/themes/$THEMEFILENAME
  else
      echo "$ERROR Failed to get $THEMEFILENAME from $THEMEURL!"
      return 1
  fi
fi

if $OVERRIDE || [[ -f ~/.p10k-override ]]; then
  curl -Lsfo ~/.p10k-override https://api.seanhelling.com/shell/terminal/themes/override
fi

if [[ -n $NEWCOLOR ]]; then
    COLOR_STRING="export ZSHCOLOR=\"$NEWCOLOR\""
elif [[ -f ~/.zshrc ]]; then
    $VERBOSE && echo "$INFO Existing .zshrc found. Attempting to preserve color settings."
    COLOR_STRING=$(cat ~/.zshrc | grep "export ZSHCOLOR=")
    if [[ $? -ne 0 ]]; then
        echo "$WARN Failed to obtain color settings; defaulting to cyan."
        COLOR_STRING="export ZSHCOLOR=\"cyan\""
    else
        $VERBOSE && echo "$INFO Existing color settings have been preserved. ($(echo $COLOR_STRING | sed 's/export ZSHCOLOR=//' | sed 's/"//' | sed 's/"//' ))"
    fi
else
    $VERBOSE && echo "$INFO No .zshrc was found, terminal color settings will be defaulted to cyan."
    COLOR_STRING="export ZSHCOLOR=\"cyan\""
fi
$VERBOSE && echo "$INFO Backing up .zshrc to $(readlink -f ~/.zsh-backup/)/"
cp ~/.zshrc ~/.zsh-backup/.zshrc-`date +"%Y%m%d-%H%M%S"`-backup &>/dev/null

if [[ $? -ne 0 ]]; then
    echo "$WARN$YELLOW Backup failed:$WHITE .zshrc"
fi
$VERBOSE && echo "$INFO Installing .zshrc type '$ZSHRCFILENAME' from $ZSHRCURL"
curl -Lsfo ~/.zshrc $ZSHRCURL
if [[ $? -eq 0 && -s ~/.zshrc ]]; then
    [[ !$QUIET ]] && echo "$SUCCESS Installed .zshrc from $ZSHRCDOMAIN"
    chmod +x ~/.zshrc
else
    echo "$ERROR Failed to get .zshrc type '$ZSHRCFILENAME' from $ZSHRCURL!"
    return 1
fi
# grab the new .zshrc lines, get the incomplete .zshrc, and concatenate them
echo -e $(echo ${COLOR_STRING})"\n"$(echo "export ZSH_THEME=\"${THEMEFILENAMESIMPLE}\"")"\n"$(echo "export NEWTERM=\"${NEWTERMTYPE}\"")"\n" | cat - ~/.zshrc > ~/.zsh-backup/temp && mv ~/.zsh-backup/temp ~/.zshrc &> /dev/null

if [[ -n ~/.hushlogin ]]; then touch ~/.hushlogin; fi

$VERBOSE && echo "$INFO Installing .zshenv from $ZSHENVURL"
curl -Lsfo ~/.zshenv $ZSHENVURL
if [[ $? -eq 0 && -s ~/.zshenv ]]; then
    [[ !$QUIET ]] && echo "$SUCCESS installed .zshenv from $ZSHRCDOMAIN"
    chmod +x ~/.zshenv
else
    echo "$ERROR Failed to get .zshenv from $ZSHRCURL!"
    return 1
fi

if [[ -f ~/.newterm.txt ]]; then
  # Forces a rebuild of cached .newterm on update
  rm ~/.newterm.txt
fi

if [[ $THEMEFILENAMESIMPLE == "powerlevel10k/powerlevel10k" && -r ~/.zshrc && -r ~/.newterm && -r ~/.p10k.zsh && $? -eq 0 ]]; then
    [[ !$QUIET ]] && echo "$SUCCESS ${GREEN}Update completed successfully.${WHITE}"
    if $INTERACTIVE; then
      exec zsh
    fi
elif [[ -r ~/.zshrc && -r ~/.newterm && -r ~/.oh-my-zsh/themes/$THEMEFILENAME && $? -eq 0 ]]; then
    [[ !$QUIET ]] && echo "$SUCCESS ${GREEN}Update completed successfully.${WHITE}"
    if $INTERACTIVE; then
      exec zsh
    fi
else
    echo "$ERROR ${RED}Update did not complete successfully. Please check the results manually.${WHITE}"
    return 1
fi