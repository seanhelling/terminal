#!/bin/zsh
newtermize() {
    LC_NUMERIC=en_US
    NEWTERMTYPE="staticflux"
    NEWTERM="staticflux"

    user="$USER"
    host="$HOSTNAME"
    LAN_IP="$(ip route get 8.8.8.8 | awk '{for(i=1;i<=NF;i++)if($i=="src")print $(i+1)}' | xargs)"
    WAN_IP="$(curl -s https://api.ipify.org)"

    if $(which lsb_release > /dev/null 2>&1); then
        LSB_I="$(lsb_release -si)"
        LSB_R="$(lsb_release -sr)"
            if [[ "$(lsb_release -sc)" == "n/a" ]]; then
                LSB_C=""
            else
                LSB_C="/%F{240}$(lsb_release -sc)"
            fi
        OS_STRING="$LSB_I %F{240}${LSB_R}%F{240}${LSB_C}%F{240}"
    else
        source /etc/os-release
        OS_STRING="${ID} ${BUILD_ID:-${VERSION_ID}}"
    fi
    
    prompt=$(sudo -nv 2>&1)
    if [ $? -eq 0 ]; then
        SUDO_STAT=0
    elif echo $prompt | grep -q '^sudo:'; then
        SUDO_STAT=1
    else
        SUDO_STAT=2
    fi

    if [[ "$(< /proc/sys/kernel/osrelease)" =~ "WSL|Microsoft" ]]; then
        if $(grep "WSL2" /proc/version > /dev/null 2>&1); then
            SYSTEM_STRING="wsl2"
        else
            SYSTEM_STRING="wsl1"
        fi
    elif [[ "$(uname -r)" =~ "aws" ]]; then
        SYSTEM_STRING="AWS"
    elif [[ "$(< /proc/sys/kernel/osrelease)" =~ "whatbox" ]]; then
        SYSTEM_STRING="Whatbox"
    elif [[ $SUDO_STAT -eq 0 || -r ~/.cache/terminal/virt-what ]]; then
        # Never prompt: run virt-what only with passwordless sudo, otherwise use
        # the value termupdate saved while sudo was available.
        if [[ $SUDO_STAT -eq 0 ]]; then
            VIRT="$(sudo -n virt-what 2>/dev/null)"
        else
            VIRT="$(< ~/.cache/terminal/virt-what)"
        fi
        if [[ $VIRT == "" ]]; then
            SYSTEM_STRING="metal"
        else
            SYSTEM_STRING="$VIRT"
        fi
    else
        SYSTEM_STRING="metal"
    fi

    case "$(arch)" in
        amd64 | x86_64 )
            ARCH_STRING="AMD64"
            ;;
        i386 | i486 | i586 | i686 )
            ARCH_STRING="x86"
            ;;
        armhf | armel | armv7l )
            ARCH_STRING="ARM/32"
            ;;
        arm64 | aarch64 )
            ARCH_STRING="ARM/64"
            ;;
        powerpc )
            ARCH_STIRNG="PowerPC"
            ;;
        ia64 )
            ARCH_STRING="Itanium"
            ;;
        * )
            ARCH_STRING="Unknown"
            ;;
    esac

    all_cpu="$(lscpu 2>&1)"

    cpu_name="$(grep "Model name:" <<< "$all_cpu" | cut -d':' -f2 | \
    sed -e 's/Processor//g' -e 's/[^ ]*-Core//g' -e 's/@.*$//g' -e 's/CPU//g' -e 's/(R)//g' -e 's/(TM)//g' \
    | xargs)"

    # count sockets
    sockets="$(grep "Socket(s)" <<< $all_cpu | cut -d':' -f2 | xargs)"
        # fix for "sockets" showing as '-' on RPi 5
        [[ $sockets == '-' ]] && sockets=1
    # cores per socket
    cps="$(grep "Core(s)" <<< "$all_cpu" | cut -d':' -f2 | xargs)"
    # count cores total
    cores="$(echo "$sockets * $cps" | bc)"
    # threads per core
    tpc="$(grep "Thread(s) per" <<< "$all_cpu" | cut -d':' -f2 | xargs)"
    # count threads total
    threads="$(echo "$cores * $tpc" | bc)"

    MEMTOTALKB=$(cat /proc/meminfo | grep MemTotal | tr -dc '0-9')
    if [ $MEMTOTALKB -gt $(expr 1024 \* 1024) ]; then
    MEMTOTAL="$(printf "%'.0f\n" $(expr $(expr MEMTOTALKB/1024/1024)+1)) GB"
    else
    MEMTOTAL="$(printf "%'.0f\n" $(expr MEMTOTALKB/1024)+0) MB"
    fi

    longhostname="$(hostname --long)"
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
    print -Pn "%F{240}"
        print -P "    %F{240}${longhostname}%F{240} / %F{240}${SYSTEM_STRING}%F{240} / %F{240}${ARCH_STRING}%F{240}"

    if [[ ${WAN_IP} != ${LAN_IP} ]]; then
        print -P "    WAN %F{240}${WAN_IP}%F{240} / LAN %F{240}${LAN_IP}%F{240}"
    else
        print -P "    IP %F{240}${WAN_IP}%F{240}"
    fi
        print -P "    %F{240}${cpu_name}%F{240} / %F{240}${cores}c%F{240}/%F{240}${threads}t%F{240} / %F{240}${MEMTOTAL}%F{240} RAM"
    print -Pn "[0m"
}

if [[ $(tput cols) -lt 65 ]]; then exit 0;
elif [[ -f ~/.newterm.txt ]]; then
    mod="$(date -r ~/.newterm.txt "+%s")"
    if [[ $(echo "$(date "+%s") - $mod" | bc) -lt 86400 || 1 -eq 0 ]]; then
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