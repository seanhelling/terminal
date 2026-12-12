<?php
header('Content-Type: text/plain');

$name = isset($name) ? $name : 'standard';

/* defaults */

$updateUrl = "https://api.seanhelling.com/shell/terminal/update";

$pluginsList = "git zsh-256color";
$debug = "false";

switch ($name) {
    case 'standard':
        $pluginsList = $pluginsList;
        break;
    case 'debug':
        $debug = "true";
        break;
    default:
        // make no changes to the default
        break;
}

$black          = '\033[0;30m';
$red            = '\033[0;31m';
$green          = '\033[0;32m';
$brown          = '\033[0;33m';
$blue           = '\033[0;34m';
$purple         = '\033[0;35m';
$cyan           = '\033[0;36m';
$lgray          = '\033[0;37m';
$dgray          = '\033[1;30m';
$lred           = '\033[1;31m';
$lgreen         = '\033[1;32m';
$yellow         = '\033[1;33m';
$lblue          = '\033[1;34m';
$lpurple        = '\033[1;35m';
$lcyan          = '\033[1;36m';
$white          = '\033[1;37m';
$reset          = '\033[0m';

/* datestamps */
$ds_update      = date('Ymd-His');                      // script run
$ds_file        = date('Ymd-His', filemtime(__FILE__)); // file update

echo<<<sh
# STATE VARIABLES WILL BE PLACED ABOVE THIS LINE.

# COLORS:
# AWS = 142
# DEFAULT = cyan
# SEAN = 039


if [[ -r ~/.newterm ]]; then ~/.newterm; echo; fi

[[ -r ~/.bin/colorslib ]] && source ~/.bin/colorslib
[[ -r ~/.zshrc_pre ]] && source ~/.zshrc_pre

export ZLE_RPROMPT_INDENT=0

DEBUG=$debug
if [[ \$TERMDEBUG == true ]]; then DEBUG=true; fi
FAIL=\$(echo -e "[{$red}FAIL{$reset}]")
WARN=\$(echo -e "[{$yellow}WARN{$reset}]")
INFO=\$(echo -e "[{$lcyan}INFO{$reset}]")
DONE=\$(echo -e "[{$green}DONE{$reset}]")
# Otherwise zsh will complain about folder permissions.
ZSH_DISABLE_COMPFIX=true 
# Path to your oh-my-zsh installation.
  export ZSH=~/.oh-my-zsh

function hostis() {
    if [[ \$(hostname -s) == \$1 ]]; then echo 0;
    elif [[ \$(hostname -s) != \$1 ]]; then echo 1;
    fi
}

export DS_UPDATE="{$ds_update}"
export DS_FILE="{$ds_file}"

function datestamp() {
    echo $(date "+%Y%m%d-%H%M%S")
}

if \$DEBUG; then echo "\$WARN In debug mode for .zshrc"; fi
if \$DEBUG; then echo "\$INFO System color is '\$ZSHCOLOR'"; fi
if \$DEBUG; then echo "\$INFO System theme is '\$ZSH_THEME'"; fi
if \$DEBUG; then echo "\$INFO running .zshrc '$name'"; fi

# If we don't have a .bin folder, make it.
if \$DEBUG; then echo "\$INFO check/create .bin"; fi
if [[ ! -d "\$HOME/.bin" ]]; then mkdir \$HOME/.bin; fi

# transfer.sh alias
if \$DEBUG; then echo "\$INFO alias transfer.sh"; fi
transfer() { if [ \$# -eq 0 ]; then echo "No arguments specified. Usage:\\necho transfer /tmp/test.md\\ncat /tmp/test.md | transfer test.md"; return 1; fi 
tmpfile=\$( mktemp -t transferXXX ); if tty -s; then basefile=\$(basename "\$1" | sed -e 's/[^a-zA-Z0-9._-]/-/g'); curl --progress-bar --upload-file "\$1" "https://transfer.sh/\$basefile" >> \$tmpfile; else curl --progress-bar --upload-file "-" "https://transfer.sh/\$1" >> \$tmpfile ; fi; cat \$tmpfile; rm -f \$tmpfile; }

# debug set
debug() {if [ -z \$TERMDEBUG ]; then export TERMDEBUG=true && echo "zshrc debug mode on."; else unset TERMDEBUG && echo "zshrc debug mode off."; fi}

# Update script

function stat_mtime_dformat() {
    date -d "$(stat -c %y \$1)" "+%Y%m%d%H%M"
}

function convert_ver_date_hr() {
    date -d \
        "$(echo \$1 | sed 's/./&-/4' | sed 's/./&-/7' | sed 's/./& /10' | sed 's/./&:/13')" \
        "+%Y-%m-%d %H:%M"
}

export LS_COLORS="ow=0:pi=1;38;5;136;48;5;254:bd=1;38;5;136;48;5;254:su=0:st=0:rs=0;38;5;246:no=0;38;5;246:tw=0:fi=0;38;5;246:sg=0:do=1;38;5;168;48;5;254:mi=1;38;5;167;48;5;254:ln=1;38;5;72:*~=0;38;5;242:mh=0:cd=1;38;5;136;48;5;254:or=1;38;5;167;48;5;254:ca=0:ex=1;38;5;100:di=1;38;5;68:so=1;38;5;168;48;5;254:*.r=0;38;5;246:*.a=0;38;5;246:*.h=0;38;5;246:*.p=0;38;5;246:*.d=0;38;5;246:*.c=0;38;5;246:*.z=1;38;5;167:*.o=0;38;5;242:*.m=0;38;5;246:*.t=0;38;5;246:*.as=0;38;5;246:*.bc=0;38;5;242:*.cr=0;38;5;246:*.md=0;38;5;246:*.go=0;38;5;246:*.py=0;38;5;246:*.ll=0;38;5;246:*css=0;38;5;246:*.ps=0;38;5;166:*.hi=0;38;5;242:*.bz=1;38;5;167:*.kt=0;38;5;246:*.cp=0;38;5;246:*.rb=0;38;5;246:*.pm=0;38;5;246:*.rs=0;38;5;246:*.js=0;38;5;246:*.el=0;38;5;246:*.gv=0;38;5;246:*.wv=0;38;5;72:*.ko=0;38;5;246:*.7z=1;38;5;167:*.lo=0;38;5;242:*.mn=0;38;5;246:*.pl=0;38;5;246:*.la=0;38;5;242:*.pp=0;38;5;246:*.cc=0;38;5;246:*.ml=0;38;5;246:*.hh=0;38;5;246:*.ex=0;38;5;246:*.di=0;38;5;246:*.td=0;38;5;246:*.ui=0;38;5;246:*.vb=0;38;5;246:*.gz=1;38;5;167:*.fs=0;38;5;246:*.jl=0;38;5;246:*.cs=0;38;5;246:*.rm=1;38;5;168:*.sh=0;38;5;246:*.so=0;38;5;246:*.nb=0;38;5;246:*.xz=1;38;5;167:*.ts=0;38;5;246:*.hs=0;38;5;246:*.otf=0;38;5;62:*.fsx=0;38;5;246:*.dot=0;38;5;246:*.rar=1;38;5;167:*.mp3=0;38;5;72:*.fon=0;38;5;62:*.cxx=0;38;5;246:*.hpp=0;38;5;246:*.inc=0;38;5;246:*.ico=0;38;5;168:*.tcl=0;38;5;246:*.img=1;38;5;167:*.wav=0;38;5;72:*.odt=0;38;5;166:*.odp=0;38;5;166:*.bib=0;38;5;246:*.idx=0;38;5;242:*.vob=1;38;5;168:*.deb=1;38;5;167:*.bak=0;38;5;242:*.xls=0;38;5;166:*.zst=1;38;5;167:*.log=0;38;5;242:*.pod=0;38;5;246:*.rtf=0;38;5;166:*.bst=0;38;5;246:*.mir=0;38;5;246:*.ps1=0;38;5;246:*.elm=0;38;5;246:*.vim=0;38;5;246:*.svg=0;38;5;168:*.asa=0;38;5;246:*.tex=0;38;5;246:*.ltx=0;38;5;246:*.def=0;38;5;246:*.mpg=1;38;5;168:*.pro=0;38;5;246:*.yml=0;38;5;246:*.kts=0;38;5;246:*.git=0;38;5;242:*.tml=0;38;5;246:*.png=0;38;5;168:*.ogg=0;38;5;72:*.sxw=0;38;5;166:*.csv=0;38;5;246:*.ttf=0;38;5;62:*.arj=1;38;5;167:*.sql=0;38;5;246:*.gvy=0;38;5;246:*.bbl=0;38;5;242:*.xcf=0;38;5;168:*.pkg=1;38;5;167:*.cgi=0;38;5;246:*.nix=0;38;5;246:*.sbt=0;38;5;246:*.avi=1;38;5;168:*.zsh=0;38;5;246:*.rst=0;38;5;246:*.mkv=1;38;5;168:*.sty=0;38;5;242:*.wmv=1;38;5;168:*.epp=0;38;5;246:*.sxi=0;38;5;166:*.ini=0;38;5;246:*.erl=0;38;5;246:*.jpg=0;38;5;168:*.ppm=0;38;5;168:*.dll=0;38;5;246:*.ilg=0;38;5;242:*.bin=1;38;5;167:*.eps=0;38;5;168:*.tmp=0;38;5;242:*.jar=1;38;5;167:*.txt=0;38;5;246:*.bcf=0;38;5;242:*.bat=0;38;5;246:*.h++=0;38;5;246:*.wma=0;38;5;72:*.gif=0;38;5;168:*.vcd=1;38;5;167:*.m4a=0;38;5;72:*.xlr=0;38;5;166:*.htm=0;38;5;246:*.m4v=1;38;5;168:*.out=0;38;5;242:*.dmg=1;38;5;167:*.xml=0;38;5;246:*.ics=0;38;5;166:*.pgm=0;38;5;168:*hgrc=0;38;5;246:*.ppt=0;38;5;166:*.kex=0;38;5;166:*.exs=0;38;5;246:*.aux=0;38;5;242:*.mov=1;38;5;168:*.doc=0;38;5;166:*.pyd=0;38;5;242:*.iso=1;38;5;167:*.c++=0;38;5;246:*.pbm=0;38;5;168:*.bsh=0;38;5;246:*.bmp=0;38;5;168:*.tar=1;38;5;167:*.psd=0;38;5;168:*.ind=0;38;5;242:*.lua=0;38;5;246:*.rpm=1;38;5;167:*.bz2=1;38;5;167:*.fnt=0;38;5;62:*.aif=0;38;5;72:*.mp4=1;38;5;168:*.tgz=1;38;5;167:*.inl=0;38;5;246:*.bag=1;38;5;167:*.fsi=0;38;5;246:*TODO=1;38;5;246:*.pyc=0;38;5;242:*.fls=0;38;5;242:*.cpp=0;38;5;246:*.flv=1;38;5;168:*.ods=0;38;5;166:*.tsx=0;38;5;246:*.blg=0;38;5;242:*.toc=0;38;5;242:*.xmp=0;38;5;246:*.apk=1;38;5;167:*.pid=0;38;5;242:*.pyo=0;38;5;242:*.csx=0;38;5;246:*.exe=0;38;5;246:*.hxx=0;38;5;246:*.pps=0;38;5;166:*.swf=1;38;5;168:*.dox=0;38;5;246:*.com=0;38;5;246:*.tif=0;38;5;168:*.cfg=0;38;5;246:*.pdf=0;38;5;166:*.pas=0;38;5;246:*.htc=0;38;5;246:*.php=0;38;5;246:*.clj=0;38;5;246:*.awk=0;38;5;246:*.mli=0;38;5;246:*.zip=1;38;5;167:*.ipp=0;38;5;246:*.mid=0;38;5;72:*.swp=0;38;5;242:*.dpr=0;38;5;246:*.tbz=1;38;5;167:*.lisp=0;38;5;246:*.tiff=0;38;5;168:*.purs=0;38;5;246:*.xlsx=0;38;5;166:*.java=0;38;5;246:*.opus=0;38;5;72:*.hgrc=0;38;5;246:*.mpeg=1;38;5;168:*.make=0;38;5;246:*.epub=0;38;5;166:*.bash=0;38;5;246:*.webm=1;38;5;168:*.json=0;38;5;246:*.toml=0;38;5;246:*.rlib=0;38;5;242:*.psm1=0;38;5;246:*.yaml=0;38;5;246:*.diff=0;38;5;246:*.dart=0;38;5;246:*.html=0;38;5;246:*.orig=0;38;5;242:*.h264=1;38;5;168:*.tbz2=1;38;5;167:*.less=0;38;5;246:*.flac=0;38;5;72:*.jpeg=0;38;5;168:*.conf=0;38;5;246:*.psd1=0;38;5;246:*.docx=0;38;5;166:*.pptx=0;38;5;166:*.lock=0;38;5;242:*.fish=0;38;5;246:*passwd=0;38;5;246:*.patch=0;38;5;246:*.cmake=0;38;5;246:*.ipynb=0;38;5;246:*.dyn_o=0;38;5;242:*.mdown=0;38;5;246:*.cache=0;38;5;242:*.class=0;38;5;242:*.toast=1;38;5;167:*.cabal=0;38;5;246:*.shtml=0;38;5;246:*shadow=0;38;5;246:*.swift=0;38;5;246:*.scala=0;38;5;246:*README=0;38;5;246:*.xhtml=0;38;5;246:*.flake8=0;38;5;246:*.gradle=0;38;5;246:*TODO.md=1;38;5;246:*.dyn_hi=0;38;5;242:*.matlab=0;38;5;246:*LICENSE=0;38;5;246:*INSTALL=0;38;5;246:*.ignore=0;38;5;246:*COPYING=0;38;5;246:*.groovy=0;38;5;246:*.config=0;38;5;246:*setup.py=0;38;5;246:*Makefile=0;38;5;246:*.gemspec=0;38;5;246:*.desktop=0;38;5;246:*Doxyfile=0;38;5;246:*TODO.txt=1;38;5;246:*configure=0;38;5;246:*COPYRIGHT=0;38;5;246:*.kdevelop=0;38;5;246:*.DS_Store=0;38;5;242:*.markdown=0;38;5;246:*README.md=0;38;5;246:*.fdignore=0;38;5;246:*.cmake.in=0;38;5;246:*.rgignore=0;38;5;246:*.gitignore=0;38;5;246:*Dockerfile=0;38;5;246:*README.txt=0;38;5;246:*.scons_opt=0;38;5;242:*.localized=0;38;5;242:*INSTALL.md=0;38;5;246:*CODEOWNERS=0;38;5;246:*.gitconfig=0;38;5;246:*SConstruct=0;38;5;246:*SConscript=0;38;5;246:*Makefile.am=0;38;5;246:*.gitmodules=0;38;5;246:*.travis.yml=0;38;5;246:*INSTALL.txt=0;38;5;246:*Makefile.in=0;38;5;242:*MANIFEST.in=0;38;5;246:*.synctex.gz=0;38;5;242:*LICENSE-MIT=0;38;5;246:*configure.ac=0;38;5;246:*CONTRIBUTORS=0;38;5;246:*.applescript=0;38;5;246:*.fdb_latexmk=0;38;5;242:*appveyor.yml=0;38;5;246:*.clang-format=0;38;5;246:*CMakeLists.txt=0;38;5;246:*LICENSE-APACHE=0;38;5;246:*.gitattributes=0;38;5;246:*CMakeCache.txt=0;38;5;242:*CONTRIBUTORS.md=0;38;5;246:*requirements.txt=0;38;5;246:*.sconsign.dblite=0;38;5;242:*CONTRIBUTORS.txt=0;38;5;246:*package-lock.json=0;38;5;242:*.CFUserTextEncoding=0;38;5;242"

if \$DEBUG; then echo "\$INFO define termupdate bootstrap"; fi
function termupdate() {
    while getopts ":V" opt; do
        case \$opt in
            V)
                RED="\e[31m"
                GRN="\e[32m"
                RST="\e[0m"
                UTD=true
                
                ZSH_CURRENT_VER="\$(curl -s https://api.seanhelling.com/sh/t/v/z)"
                NEWTERM_CURRENT_VER="\$(curl -s https://api.seanhelling.com/sh/t/v/n/\${NEWTERM})"
                THEME_CURRENT_VER="\$(curl -s https://api.seanhelling.com/sh/t/v/t/\${ZSH_THEME})"

                ZSH_PRESENT_VER="\$(stat_mtime_dformat ~/.zshrc)"
                NEWTERM_PRESENT_VER="\$(stat_mtime_dformat ~/.newterm)"
                THEME_PRESENT_VER="\$(stat_mtime_dformat ~/.oh-my-zsh/themes/\${ZSH_THEME}.zsh-theme)"

                if [[ \$ZSH_CURRENT_VER -le \$ZSH_PRESENT_VER ]]; then
                    printf "%-20s\${GRN}%s\${RST}\n" ".zshrc" "\$(convert_ver_date_hr \${ZSH_CURRENT_VER})"
                else
                    printf "%-20s\${RED}%s\${RST}\n" ".zshrc" "\$(convert_ver_date_hr \${ZSH_CURRENT_VER})"
                    UTD=false
                fi

                if [[ \$NEWTERM_CURRENT_VER -le \$NEWTERM_PRESENT_VER ]]; then
                    printf "%-20s\${GRN}%s\${RST}\n" "newterm (\${NEWTERM})" "\$(convert_ver_date_hr \${NEWTERM_CURRENT_VER})"
                else
                    printf "%-20s\${RED}%s\${RST}\n" "newterm (\${NEWTERM})" "\$(convert_ver_date_hr \${NEWTERM_CURRENT_VER})"
                    UTD=false
                fi

                if [[ \$THEME_CURRENT_VER -le \$THEME_PRESENT_VER ]]; then
                    printf "%-20s\${GRN}%s\${RST}\n" "theme (\${ZSH_THEME})" "\$(convert_ver_date_hr \${THEME_CURRENT_VER})"
                else
                    printf "%-20s\${RED}%s\${RST}\n" "theme (\${ZSH_THEME})" "\$(convert_ver_date_hr \${THEME_CURRENT_VER})"
                    UTD=false
                fi
                
                if \$UTD; then
                    echo -e "You are up to date."
                else
                    echo -e "There is an update available."
                fi

                return
                ;;
        esac
    done
    curl -Lso ~/.bin/termupdate.sh {$updateUrl}
    chmod +x ~/.bin/termupdate.sh
    source ~/.bin/termupdate.sh
}

# Get system type
if \$DEBUG; then echo "\$INFO determining system type"; fi
if [[ -n \$WSL_INTEROP ]]; then
    if \$DEBUG; then echo "\$INFO system is WSL2"; fi
    SYSTYPE="WSL2"
elif grep -q Microsoft /proc/sys/kernel/osrelease; then
    if \$DEBUG; then echo "\$INFO system is WSL1"; fi
    SYSTYPE="WSL1"
elif [[ \$(sudo -n dmidecode --string system-uuid 2> /dev/null | cut -c1-3) == "ec2" ]]; then
    if \$DEBUG; then echo "\$INFO system is AWS EC2"; fi
    SYSTYPE="EC2"
elif [[ -e /proc/device-tree/model && \$(cat /proc/device-tree/model | cut -c1-14) == "Raspberry Pi 4" ]]; then
    if \$DEBUG; then echo "\$INFO system is RPI 4"; fi
    SYSTYPE="RPI4"
else
    if \$DEBUG; then echo "\$INFO system is probably bare metal PC"; fi
    SYSTYPE="METAL"
fi

# If running under WSL...
if \$DEBUG; then echo "\$INFO check for WSL"; fi
if [[ \$SYSTYPE == "WSL2" ]]; then
    if \$DEBUG; then echo "\$DONE detected WSL 2, assign variables"; fi
    # set DISPLAY variable for X forwarding
    # export DISPLAY=\$(ipconfig.exe | grep 'vEthernet (WSL)' -A4 | cut -d":" -f 2 | tail -n1 | sed -e 's/\s*//g'):0.0
    # export DISPLAY=\$(cat /etc/resolv.conf | grep nameserver | awk '{print \$2; exit;}'):0.0
elif [[ \$SYSTYPE == "WSL1" ]]; then
    if \$DEBUG; then echo "\$DONE detected WSL 1, assign variables"; fi
    # set DISPLAY variable for X forwarding
    # export DISPLAY="127.0.0.1:0.0"
else 
    if \$DEBUG; then echo "\$WARN not in WSL, variables not set"; fi
fi

# if [[ -n \$SSH_CLIENT ]]; then
#     export DISPLAY="\$SSH_CLIENT:0"
# elif [[ -n \$SSH_CONNECTION ]]; then
#     export DISPLAY="\$SSH_CONNECTION:0"
# fi

# To display Hostname & PWD_Name as title text
if \$DEBUG; then echo "\$INFO assign username/hostname for title"; fi
USERNAME=\$(whoami)
HOSTNAME=\$(hostname -s)
DISABLE_AUTO_TITLE="true"

# Refresh the custom title when the directory changes. Changed from precmd as it shall suppress the set-title function below

function current-dir() {
    if [[ \$PWD == \$HOME ]]; then echo "";
    else; echo " : \$(basename \$PWD)"; fi
}
if \$DEBUG; then echo "\$INFO define set-title bootstrap"; fi
function set-title() {
    if [[ \$TERM != 'xterm-256color' ]]; then return; fi
    window_title="\\033]0;\$USERNAME@\$HOSTNAME\$(current-dir)\\007"
    echo -ne "\$window_title"
}

if \$DEBUG; then echo "\$INFO redefine chpwd"; fi
function chpwd () {
    set-title
}

if \$DEBUG; then echo "\$INFO redefine trapalrm"; fi
TMOUT=1
TRAPALRM() {
    set-title
}

# alias ogclear="$(which clear)"
if [[ -r \${HOME}/.newterm ]]; then alias clear="\$(which clear); \${HOME}/.newterm"; fi

# Compress script
if \$DEBUG; then echo "\$INFO compress()"; fi
compress(){
    [[ (-z \$1) ]] && echo 'Error: must input a file.' && return 1
    [[ (-z \$2) ]] && echo "Compressing (multi-threaded, bzip2) to ./\$1.bz2."
    if [[ (-z \$2) ]]; then dest="\$1.bz2" else dest=\$2 fi
    src=\$1
    tar cf - \$src -P | pv -F '%b done | %r rt | %a avg | %p %t %e' -s \$(ogdu -sb \$src | awk '{print \$1}') | pbzip2 --fast > \$dest
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO compresshard()"

compresshard(){
    [[ (-z \$1) ]] && echo 'Error: must input a file.' && return 1
    [[ (-z \$2) ]] && echo "Compressing (multi-threaded, bzip2, best) to ./\$1.bz2."
    if [[ (-z \$2) ]]; then dest="\$1.bz2" else dest=\$2 fi
    src=\$1
    tar cf - \$src -P | pv -F '%b done | %r rt | %a avg | %p %t %e' -s \$(ogdu -sb \$src | awk '{print \$1}') | pbzip2 -r --best -k -c > \$dest
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO compres()"

compres(){
    [[ (-z \$1) ]] && echo 'Error: must input a file.' && return 1
    [[ (-z \$2) ]] && echo "Compressing (single-threaded, bzip2) to ./\$1.bz2."
    if [[ (-z \$2) ]]; then dest="\$1.bz2" else dest=\$2 fi
    src=\$1
    tar cf - \$src -P | pv -F '%b done | %r rt | %a avg | %p %t %e' -s \$(ogdu -sb \$src | awk '{print \$1}') | bzip2 > \$dest
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO comprez()"

comprez(){
    [[ (-z \$1) ]] && echo 'Error: must input a file.' && return 1
    [[ (-z \$2) ]] && echo "Compressing (single-threaded, zip) to ./\$1.zip."
    if [[ (-z \$2) ]]; then dest="\$1.zip" else dest=\$2 fi
    src=\$1
    pv \$src -F '%b done | %r rt | %a avg | %p %t %e' -s \$(ogdu -sb \$src | awk '{print \$1}') | zip -qr > \$dest
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO ztore()"

ztore(){
    [[ (-z \$1) ]] && echo 'Error: must input a file.' && return 1
    [[ (-z \$2) ]] && echo "Storing (no compression, zip) to ./\$1.zip."
    if [[ (-z \$2) ]]; then dest="\$1.zip" else dest=\$2 fi
    src=\$1
    pv \$src -F '%b done | %r rt | %a avg | %p %t %e' -s \$(ogdu -sb \$src | awk '{print \$1}') | zip -0 -qr > \$dest
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO wasabi()"

wasabi() {
    if [[ -z \$1 ]]; then
        echo "You must specify an operation."
        exit 1;
    fi
    operation=\$1
    shift
    aws s3 \$operation --endpoint-url=https://s3.wasabisys.com --profile=wasabi \$@
}


[[ \$DEBUG == 'true' ]] && echo -e "\$INFO curlstat()"

curlstat() {
    echo "\\n    > curl \$(curl -V | head -1 | cut -f2 -d' ')"
    curl -Lso /dev/null -w "\\
    final req:  %{url_effective}\\n\\
       server:  %{remote_ip} : %{remote_port}\\n\\
     response:  HTTP/%{http_version} %{http_code}\\n\\
    MIME type:  %{content_type}\\n\\
-----------------------------------------\\n\\
   speed (up):  %{speed_upload} B/s\\n\\
 speed (down):  %{speed_download} B/s\\n\\
   bytes (up):  %{size_upload} B\\n\\
 bytes (down):  %{size_download} B\\n\\
-----------------------------------------\\n\\
   namelookup:  %{time_namelookup}s\\n\\
   tcpconnect:  %{time_connect}s\\n\\
   appconnect:  %{time_appconnect}s\\n\\
  pretransfer:  %{time_pretransfer}s\\n\\
     redirect:  %{time_redirect}s\\n\\
starttransfer:  %{time_starttransfer}s\\n\\
-----------------------------------------\\n\\
        total:  %{time_total}s\\n" "\$@"

        
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO backspace()"

backspace() {
    echo -ne "\r"
    #LENGTH=\${#1}
    LENGTH=\$(tput cols)
    for i in \$(seq \$LENGTH); do
        echo -ne " "
    done
    for i in \$(seq \$LENGTH); do
        echo -ne "\r"
    done
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO mkcd()"

mkcd() {
    mkdir -p \$@ && cd \${@:\$#}
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO qd()"

qd() {
    if [[ -n \$1 ]]; then FILE=\$1; else FILE="output.nc"; fi
    if [[ -n \$2 ]]; then PORT=\$2; else PORT="3000"; fi
    echo -ne "writing from port \${PORT} to \${FILE}..."
    nc -l \$PORT > \$FILE
    echo -n " done, "
    SIZE=$(ogdu -sbh test.file | awk '{print \$1}')
    echo "\$SIZE transferred."
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO qcp()"

qcp() {
    if [[ -n \$1 ]]; then
        if [[ -e \$1 ]]; then
            FILE=\$1;            
        else
            echo "Invalid file \"\$1\"."
            return;
        fi
    else
        echo "You must specify a file."; return;
    fi
    if [[ -n \$2 ]]; then DEST=\$2; else echo "You must specify a destination."; return; fi
    if [[ -n \$3 ]]; then PORT=\$3; else PORT='3000'; fi

    if [[ -z \$FILE ]]; then
        cat - | nc \$DEST \$PORT
    else
        pv \$FILE | nc -w 1 \$DEST \$PORT
    fi
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO vcp()"

vcp() {
    if [[ -n \$1 ]]; then
        if [[ -e \$1 ]]; then
            FILE=\$1;            
        else
            echo "Invalid file \"\$1\"."
            return;
        fi
    else
        echo "You must specify a source."; return;
    fi
    if [[ -n \$2 ]]; then
        DEST=\$2
    else
        echo "You must specify a destination."; return;
    fi

    pv \$FILE > \$DEST
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO t7()"

t7() {
    [[ (-z \$1) ]] && echo 'Error: must input a file' && return 1
    if [[ (-z \$2) ]]; then dest="\$1.7z" else dest=\$2 fi
    src=\$1

    echo ""
    echo -e " \$(realpath \$src) {$dgray}=>{$reset} \$(realpath \$dest)" 

    if [[ -e \$dest ]]; then
        echo -en "{$dgray}expanding {$reset}\$src{$dgray} in preparation for merge...{$reset}"
        7za x -so \$dest | pv -F '%b done | %r rt | %a avg | %p %t %e' -s \$(du -sb \$dest | awk '{print \$1}') | sudo tar xf - --skip-old-files
        if [[ $? -eq 0 ]]; then
            backspace
            echo -e "{$dgray} expanded \$src.{$reset}"
            MESSAGE="removing old archive..."
            echo -n "\$MESSAGE"
            sudo rm \$dest
            backspace
            echo -e "{$dgray}Removed old archive.{$reset}"
        else
            backspace
            echo -e "{$red}FATAL{$reset}: encountered expansion error..."
            return 1
        fi
    fi

    MESSAGE="scanning source, please wait..."
    echo -en " {$lgray}\$MESSAGE{$reset}" ; \
    SIZE=\$(du -sb \$src | awk '{print \$1}') ; \
    backspace
    
    tar cf - \$src | pv -F ' %b done | %r RT | %a AV %p %t/%e ' -s \$SIZE | 7z a -si -y -bsp0 -bso0 -mx=7 \$dest

    echo ""
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO unt7()"

unt7() {
    [[ (-z \$1) ]] && echo 'Error: must input a file' && return 1
    echo ""
    for src in "\$@"; do
    echo "  \$(realpath \$src) => \$(realpath \$(pwd))"
    7za x -so \$src | pv -F ' %b done | %r RT | %a AV %p %t/%e ' -s \$(ogdu -sb \$src | awk '{print \$1}') | sudo tar xf - 2>/dev/null
    echo ""
    done
}

b7() {
    [[ (-z \$1) ]] && echo 'Error: must input a file' && return 1
    if [[ (-z \$2) ]]; then dest="\$1.7z" else dest=\$2 fi
    src=\$1

    echo -e "  \$(realpath \$src) {$dgray}=>{$reset} \$(realpath \$dest)" 
    7za a -y -bso0 -bse2 -ms=off -mm=bzip2 -mmt=`nproc` -mx=7 \$dest \$src
}

unb7() {
    [[ (-z \$1) ]] && echo 'Error: must input a file' && return 1
    src=\$1

    for src in "\$@"; do
        echo "  \$(realpath \$src) {$dgray}=>{$reset} \$(realpath \$(pwd))"
        7za x -y -ms=off -mm=bzip2 -mmt=`nproc` \$src
    done
    7za x -y -bso0 -bse2 -ms=off -mm=bzip2 -mmt=`nproc` -mx=7 \$dest
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO untar()"

untar() {
    pv \$1 | tar xf -
}

[[ \$DEBUG == 'true' ]] && echo -e "\$INFO untardel()"

untardel() {
    pv \$1 | tar xjf - && rm -r \$1
}

# Program settings preference aliases
if \$DEBUG; then echo "\$INFO define custom command aliases"; fi

which mvg &> /dev/null
if [[ \$? -eq 0 ]]; then
alias mv="\$(which mvg) -g"
fi

which cpg &> /dev/null
if [[ \$? -eq 0 ]]; then
alias cp="\$(which cpg) -g"
fi

alias ogdu=\$(which du)
du() {ogdu -h \$*}
dus() {ogdu --summarize --human-readable --one-file-system \$* 2>/dev/null}
du1() {ogdu -h -d1 --one-file-system \$* | sort -h}

alias ncdu="ncdu -x -q --exclude-caches"

alias all="which -a"

alias tmux="TERM=xterm-256color tmux"

# alias tb="nc termbin.com 9999"
alias tb="bash -c '(exec 3<>/dev/tcp/tb.sfx.dev/9999; cat >&3; cat <&3; exec 3<&-)'"

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion. Case
# sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment the following line to disable bi-weekly auto-update checks.
DISABLE_AUTO_UPDATE="true"

# Uncomment the following line to change how often to auto-update (in days).
# export UPDATE_ZSH_DAYS=13

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
DISABLE_UNTRACKED_FILES_DIRTY="true"

# Which plugins would you like to load? (plugins can be found in ~/.oh-my-zsh/plugins/*)
# Custom plugins may be added to ~/.oh-my-zsh/custom/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
if \$DEBUG; then echo "\$INFO define oh-my-zsh plugins"; fi
plugins=($pluginsList)

gethomefor() {
    printf "%s" "\$(getent passwd \${1:-USER} | cut -d: -f6)"
}

PHOME="$(gethomefor \${SUDO_USER:-\${USER}})"
# User configuration
if \$DEBUG; then echo "\$INFO define path"; fi
[[ -z \$PATH ]] && export PATH="\$PATH:\${PHOME}/.bin:\${PHOME}/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:."
export PATH="\$PATH:."
export PATH="\$(echo \$PATH | tr ':' \$'\\n' | awk '{ if (!h[\$0]) { print \$0; h[\$0]=1 } }' | tr \$'\\n' ':' | tr -s ':' | sed -E 's/(^:|:$)//')"

export PV_FORMAT=" %b done | %r RT | %a AV %p %t/%e "

# Machine-specific variables
if \$DEBUG; then echo "\$INFO set machine-specific variables"; fi
if [[ \$(hostis luminate) -eq 0 ]]; then
    if \$DEBUG; then echo "\$DONE establish specific variables for luminate"; fi
    export DOCKER_HOST=tcp://localhost:2375
elif [[ \$(hostis carbon) -eq 0 ]]; then
    if \$DEBUG; then echo "\$DONE establish specific variables for carbon"; fi
elif [[ \$(hostis integrity) -eq 0 ]]; then
    if \$DEBUG; then echo "\$DONE establish specific variables for integrity"; fi
else
    if \$DEBUG; then echo "\$WARN no specific variables to establish for \$(hostname -s)"; fi
fi

if \$DEBUG; then echo "\$INFO handover to oh-my-zsh"; fi
source \$ZSH/oh-my-zsh.sh

if \$DEBUG; then echo "\$INFO checking for 256-color support"; fi
if [ ! -d "\$ZSH_CUSTOM/plugins/zsh-256color" ]; then
    LAST=\$PWD
    cd \$ZSH_CUSTOM/plugins
    git clone -q https://github.com/chrissicool/zsh-256color
    cd \$LAST
    echo "\$WARN 256-color support was not found; installed"
else
    if \$DEBUG; then echo "\$INFO 256-color support found"; fi
fi

if \$DEBUG; then echo "\$DONE .zshrc load complete"; fi


[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
[[ -r ~/.zshrc_post ]] && source ~/.zshrc_post

sh;
?>