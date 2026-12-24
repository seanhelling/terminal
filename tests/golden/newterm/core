#!/bin/zsh
newtermize() {
    LC_NUMERIC=en_US
    NEWTERMTYPE="core"
    NEWTERM="core"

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
        OS_STRING="$LSB_I %F{240}${LSB_R}%F{235}${LSB_C}%F{235}"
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
    "     [38;2;14;37;53m·[38;2;51;146;215m=[38;2;38;106;155m·  [38;2;100;102;104m           __        __  _      ______            [0m"
"    [38;2;49;131;191m=[38;2;48;136;199m=[38;2;44;91;125m-[38;2;19;44;62m.  [38;2;100;102;104m     _____/ /_____  / /_(_)____/ __/ /_  ___  __  [0m"
"  [38;2;42;112;163m-[38;2;57;149;215m+[38;2;20;67;102m:[38;2;60;85;102m-[38;2;208;208;208m%[38;2;152;152;152m*[38;2;40;40;40m. [38;2;100;102;104m    / ___/ __/ __ \\/ __/ / ___/ /_/ / / / / |/_/  [0m"
"[38;2;33;88;128m·[38;2;58;157;228m+[38;2;37;101;147m-[38;2;24;63;92m·  [38;2;100;102;104m·[38;2;153;155;157m*[38;2;239;239;239m%[38;2;131;131;131m·[38;2;100;102;104m   (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ />  <    [0m"
"  [38;2;42;113;164m-[38;2;57;149;215m+[38;2;18;65;98m:[38;2;59;82;99m-[38;2;208;208;208m%[38;2;155;155;155m*[38;2;43;43;43m. [38;2;100;102;104m   /____/\\__/\\__-_/\\__/_/\\___/_/ /_/\\____/_/|_|   [0m"
"   [38;2;11;30;44m.[38;2;50;132;192m=[38;2;49;137;200m=[38;2;46;92;124m-[38;2;20;44;61m.  [38;2;100;102;104m    [38;2;15;15;15m─[38;2;30;30;30m─[38;2;45;45;45m─[38;2;60;60;60m─[38;2;75;75;75m─[38;2;90;90;90m─[38;2;105;105;105m─[38;2;120;120;120m─[38;2;135;135;135m─[38;2;150;150;150m─[38;2;165;165;165m─[38;2;180;180;180m─[38;2;195;195;195m─[38;2;210;210;210m─[38;2;225;225;225m─[38;2;240;240;240m─ [38;5;033m<·=·>[0m [38;2;240;240;240m─[38;2;240;240;240m─[38;2;225;225;225m─[38;2;210;210;210m─[38;2;195;195;195m─[38;2;180;180;180m─[38;2;165;165;165m─[38;2;150;150;150m─[38;2;135;135;135m─[38;2;120;120;120m─[38;2;105;105;105m─[38;2;90;90;90m─[38;2;75;75;75m─[38;2;60;60;60m─[38;2;45;45;45m─[38;2;30;30;30m─[38;2;15;15;15m─ "
"     [38;2;15;38;55m·[0m[38;2;52;148;217m=[0m[38;2;39;108;158m·[0m       [38;2;100;102;104mcore infrastructure / glen cove[0m"
    )

    print -Pn "%F{240}"

    echo "" # add space before the ascii art

    for i in ${lines[@]}; do
        echo -e "   ${i}"
    done

    echo ""
    print -Pn "%F{235}"
        print -P "    %F{240}${longhostname}%F{235} / %F{240}${SYSTEM_STRING}%F{235} / %F{240}${ARCH_STRING}%F{235}"

    if [[ ${WAN_IP} != ${LAN_IP} ]]; then
        print -P "    WAN %F{240}${WAN_IP}%F{235} / LAN %F{240}${LAN_IP}%F{235}"
    else
        print -P "    IP %F{240}${WAN_IP}%F{235}"
    fi
        print -P "    %F{240}${cpu_name}%F{235} / %F{240}${cores}c%F{235}/%F{240}${threads}t%F{235} / %F{240}${MEMTOTAL}%F{235} RAM"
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