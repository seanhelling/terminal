<?php
require_once '/usr/share/php/Text/Figlet.php';
ini_set('error_log', '/var/log/php/newterm-error.log');
header('Content-Type: text/plain');

$basic = false;
if (isset($_GET['n'])) {
    $name = $_GET['n'];
}
else {$name = 'sfx';}

if ($name == 'basic') {
    $basic = true;
    $name = 'sfx';
}

$file_timeout_days  = 1;
$file_timeout       = $file_timeout_days * 24 * 60 * 60;
$target_file        = '~/.newterm.txt';

// $name = 'sfx';

/* functions */
function escapeForShell(&$input, $values) {
    foreach($values as $key => $val) {
        $input = str_replace($key, $val, $input);
    }
    return $input;
}

function escapeLine(&$input) {
    $replaceValues = [
        '\\'    =>  '\\\\',     // zsh-escape backslashes
        ','     =>  '\-',           // change commads to dashes
        '`'     =>  '\\\\',     // change backticks into zsh-escaped backslashes
        '\"'     =>  '-'            // change quotes to dashes
    ];
    escapeForShell($input, $replaceValues);
    return $input;
}

function escapeWhole(&$input) {
    $replaceValues = [
        '\\'    =>  '\\\\',     // zsh-escape backslashes
        ','     =>  '\-',       // change commads to dashes
        '`'     =>  '\\\\',     // change backticks into zsh-escaped backslashes
        // '|'     =>  '\|',       // change bar into... escaped bar?
    ];
    escapeForShell($input, $replaceValues);
    return $input;
}

function figlet($text, $font = 'rounded') {
    $figlet = new Text_Figlet();
    $figlet->LoadFont($font.'.flf');
    return $figlet->LineEcho($text);
}

function makeHeader($text, $font = 'rounded') {
    $array = explode("\n", figlet($text, $font));
    $longLength = max(array_map('strlen', $array));
    $result = '';
    foreach ($array as $key => $line) {
        if (ctype_space($line)) {continue;} // skip lines that are entirely whitespace
        escapeLine($line);
        $line = str_pad($line, $longLength, ' ', STR_PAD_RIGHT);
        $result = $result."\"".$line."\"";
        if ($key+1 < sizeof($array)) {$result = $result.PHP_EOL;}
    }
    return $result;
}

/* headers */
const STATICFLUX_HEADER = '
"         __        __  _      ______           "
"   _____/ /_____  / /_(_)____/ __/ /_  _____ __"
"  / ___/ __/ __ \/ __/ / ___/ /_/ / / / // |/ /"
" (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ / >  <  "
"/____/\__/\__-_/\__/_/\___/_/ /_/\____//_/|_|  "
';
const MIMOCAD_HEADER = '
"    __  ____                 _________    ____  "
"   /  |/  (_)_______  ____  / ____/   |  / __ \ "
"  / /|_/ / / __  __ \/ __ \/ /   / /| | / / / / "
" / /  / / / / / / / / /_/ / /___/ ___ |/ /_/ /  "
"/_/  /_/_/_/ /_/ /_/\____/\____/_/  |_/_____/   "
';
const STATICFLUX_AWS_HEADER = '
"╭┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┬┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈╮"
"│          __        __  _      ______  ╘═══════════ us-east-1 ═════════╡"
"│    _____/ /_____  / /_(_)____/ __/ /_  _____ __    ______      _____  │"
"│   / ___/ __/ __ \/ __/ / ___/ /_/ / / / // |/ /   / _  \ \ /\ / / __\ │"
"│  (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ / >  <    | (_| |\ V  V /\__ \ │"
"│ /____/\__/\__-_/\__/_/\___/_/ /_/\____//_/|_|     \__-_| \_/\_/ /___/ │"
"╰┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈┈╯"
';
const STATICFLUX_HETZNER_HEADER = '
"         __        __  _      ______          "
"   _____/ /_____  / /_(_)____/ __/ /_  ___  __"
"  / ___/ __/ __ \/ __/ / ___/ /_/ / / / / |/_/"
" (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ />  <  "
"/____/\__/\__-_/\__/_/\___/_/ /_/\____/_/|_|  "
"╒════════════════ us-east-2 ═════════════════╕"
"╽     _  _ ____ ___ ___  _  _ ____ ____      ╽"
"┃     |__| |___  |    /  |\ | |___ |__/      ┃"
"╿     |  | |___  |   /__ | \| |___ |  \      ╿"
"╰────────────────────────────────────────────╯"
';
// const STATICFLUX_DIGITALOCEAN_HEADER= '

// "   .+%@@@@%+.              __        __  _      ______            "
// "  *@@#+--+#@@*       _____/ /_____  / /_(_)____/ __/ /_  ___  __  "
// " -@@/      \@@#     / ___/ __/ __ \/ __/ / ___/ /_/ / / / / |/_/  "
// " -=-        #@@    (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ />  <    "
// "           /@@#    /____/\__/\__-_/\__/_/\___/_/ /_/\____/_/|_|   "
// " ||==|||=+#@@*     ═════════════════ us-east-4 ═════════════════  "
// "   +%.  @@%+:      digitalocean / new york city                   "
// ';
// const STATICFLUX_DIGITALOCEAN_HEADER = '
// "         ▒              __        __  _      ______            "
// "       ▒          _____/ /_____  / /_(_)____/ __/ /_  ___  __  "
// "     ▒   ▓       / ___/ __/ __ \/ __/ / ___/ /_/ / / / / |/_/  "
// "   ▒       ▓    (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ />  <    "
// "     ▒   ▓      /____/\__/\__-_/\__/_/\___/_/ /_/\____/_/|_|   "
// "       ▒        ═════════════════ us-east-4 ═════════════════  "
// "         ▒      digitalocean / new york city                   "
// ';
const STATICFLUX_DIGITALOCEAN_HEADER = '
"     [38;2;14;37;53m.[0m[38;2;51;146;215m=[0m[38;2;38;106;155m-[0m  [38;2;100;102;104m           __        __  _      ______            [0m"
"    [38;2;49;131;191m=[0m[38;2;48;136;199m=[0m[38;2;44;91;125m-[0m[38;2;19;44;62m.[0m  [38;2;100;102;104m     _____/ /_____  / /_(_)____/ __/ /_  ___  __  [0m"
"  [38;2;42;112;163m-[0m[38;2;57;149;215m+[0m[38;2;20;67;102m:[0m[38;2;60;85;102m-[0m[38;2;208;208;208m%[0m[38;2;152;152;152m+[0m[38;2;40;40;40m.[0m [38;2;100;102;104m    / ___/ __/ __ \/ __/ / ___/ /_/ / / / / |/_/  [0m"
"[38;2;33;88;128m-[0m[38;2;58;157;228m+[0m[38;2;37;101;147m-[0m[38;2;24;63;92m:[0m  [38;2;100;102;104m=[0m[38;2;153;155;157m*[0m[38;2;239;239;239m@[0m[38;2;131;131;131m+[0m[38;2;100;102;104m   (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ />  <    [0m"
"  [38;2;42;113;164m-[0m[38;2;57;149;215m+[0m[38;2;18;65;98m:[0m[38;2;59;82;99m-[0m[38;2;208;208;208m%[0m[38;2;155;155;155m*[0m[38;2;43;43;43m.[0m [38;2;100;102;104m   /____/\__/\__-_/\__/_/\___/_/ /_/\____/_/|_|   [0m"
"   [38;2;11;30;44m.[0m[38;2;50;132;192m=[0m[38;2;49;137;200m=[0m[38;2;46;92;124m-[0m[38;2;20;44;61m.[0m     [38;2;15;15;15m─[38;2;30;30;30m─[38;2;45;45;45m─[38;2;60;60;60m─[38;2;75;75;75m─[38;2;90;90;90m─[38;2;105;105;105m─[38;2;120;120;120m─[38;2;135;135;135m─[38;2;150;150;150m─[38;2;165;165;165m─[38;2;180;180;180m─[38;2;195;195;195m─[38;2;210;210;210m─[38;2;225;225;225m─[38;2;240;240;240m─ [38;2;58;157;228mus-east-4[38;2m [38;2;240;240;240m─[38;2;240;240;240m─[38;2;225;225;225m─[38;2;210;210;210m─[38;2;195;195;195m─[38;2;180;180;180m─[38;2;165;165;165m─[38;2;150;150;150m─[38;2;135;135;135m─[38;2;120;120;120m─[38;2;105;105;105m─[38;2;90;90;90m─[38;2;75;75;75m─[38;2;60;60;60m─[38;2;45;45;45m─[38;2;30;30;30m─[38;2;15;15;15m─  [0m"
"     [38;2;15;38;55m.[0m[38;2;52;148;217m=[0m[38;2;39;108;158m-[0m  [38;2;100;102;104m     digitalocean / new york city                 [0m"
';

const MEGAN_HEADER = '
"  /\/\   ___  ____  ____ ____  "
" /    \ / _ \/ _  |/ _  |  _ \ "
"/ /\/\ \  __/ (_| | (_| | | | |"
"\/    \/\___|\__  |\__-_|_| |_|"
"             |___/             " 
';
// const JESS_HEADER = '
// "  __                      "
// " /   /      /    /        "
// "(___(  ___ (___ (___      "
// "   )| |   )|    |   )\   )"
// "__/ | |__/ |__  |  /  \_/ "
// "                       /  "
// ';

const SEAN_HEADER = '
"    _____                  "
"   / ___/___  ____  ____   "
"   \__ \/ _ \/ __ \/ __ \  "
"  ___/ /  __/ /_/ / / / /  "
"/____/ \___/\_ /_/_/ /_/   "
';

const SEAN_HEADER_2 = '
"     ________  ____  ____  "
"    / ___/ _ \/ __ \/ __ \ "
"   (__  )  __/ /_/ / / / / "
"  /____/\___/\_\-_/_/ /_/  "
';

function staticfluxNewHeader($zone = 'us-east-4', $color = '012', $bottomLineContent = 'digitalocean / new york city') {
$leftLine = <<<SH
[38;2;15;15;15m─[38;2;30;30;30m─[38;2;45;45;45m─[38;2;60;60;60m─[38;2;75;75;75m─[38;2;90;90;90m─[38;2;105;105;105m─[38;2;120;120;120m─[38;2;135;135;135m─[38;2;150;150;150m─[38;2;165;165;165m─[38;2;180;180;180m─[38;2;195;195;195m─[38;2;210;210;210m─[38;2;225;225;225m─[38;2;240;240;240m─
SH;
$rightLine = <<<SH
[38;2;240;240;240m─[38;2;240;240;240m─[38;2;225;225;225m─[38;2;210;210;210m─[38;2;195;195;195m─[38;2;180;180;180m─[38;2;165;165;165m─[38;2;150;150;150m─[38;2;135;135;135m─[38;2;120;120;120m─[38;2;105;105;105m─[38;2;90;90;90m─[38;2;75;75;75m─[38;2;60;60;60m─[38;2;45;45;45m─[38;2;30;30;30m─[38;2;15;15;15m─
SH;
if (strlen($zone) < 9) {
    $diff = 9 - strlen($zone);
    $spacesL = str_repeat(' ', $diff/2 + $diff%2);
    $spacesR = str_repeat(' ', $diff/2);
}
elseif (strlen($zone) < 11) {
    $spacesL = ''; $spacesR = '';
}
else {
    $diff = 45 - strlen($zone);
    $spacesL = str_repeat(' ', $diff/2);
    $spacesR = str_repeat(' ', $diff/2 + $diff%2);
    $leftLine = ''; $rightLine = '';
}

return <<< SH
"     [38;2;14;37;53m·[38;2;51;146;215m=[38;2;38;106;155m·  [38;2;100;102;104m           __        __  _      ______            [0m"
"    [38;2;49;131;191m=[38;2;48;136;199m=[38;2;44;91;125m-[38;2;19;44;62m.  [38;2;100;102;104m     _____/ /_____  / /_(_)____/ __/ /_  ___  __  [0m"
"  [38;2;42;112;163m-[38;2;57;149;215m+[38;2;20;67;102m:[38;2;60;85;102m-[38;2;208;208;208m%[38;2;152;152;152m*[38;2;40;40;40m. [38;2;100;102;104m    / ___/ __/ __ \/ __/ / ___/ /_/ / / / / |/_/  [0m"
"[38;2;33;88;128m·[38;2;58;157;228m+[38;2;37;101;147m-[38;2;24;63;92m·  [38;2;100;102;104m·[38;2;153;155;157m*[38;2;239;239;239m%[38;2;131;131;131m·[38;2;100;102;104m   (__  ) /_/ /_/ / /_/ / /__/ __/ / /_/ />  <    [0m"
"  [38;2;42;113;164m-[38;2;57;149;215m+[38;2;18;65;98m:[38;2;59;82;99m-[38;2;208;208;208m%[38;2;155;155;155m*[38;2;43;43;43m. [38;2;100;102;104m   /____/\__/\__-_/\__/_/\___/_/ /_/\____/_/|_|   [0m"
"   [38;2;11;30;44m.[38;2;50;132;192m=[38;2;49;137;200m=[38;2;46;92;124m-[38;2;20;44;61m.  [38;2;100;102;104m   {$spacesL}{$leftLine} [38;5;{$color}m{$zone}[0m {$rightLine}{$spacesR}"
"     [38;2;15;38;55m·[0m[38;2;52;148;217m=[0m[38;2;39;108;158m·[0m       [38;2;100;102;104m{$bottomLineContent}[0m"
SH;}

/* lsides */
const STATICFLUX_LSIDE  = "Staticflux";
const SFX_AWS_LSIDE     = STATICFLUX_LSIDE." AWS EC2";

/* colors */
const RESET             = "\e[0m";
const BOLD              = "%B";

const WHITE             = "%F{015}";
const GREEN             = "%F{002}";
const BGREEN            = "%F{010}";
const CYAN              = "%F{006}";
const BCYAN             = "%F{014}";
const BLUE              = "%F{004}";
const BBLUE             = "%F{012}";
const GRAY              = "%F{240}";
const BGRAY             = "%F{008}";
const YELLOW            = "%F{003}";
const BYELLOW           = "%F{011}";
const RED               = "%F{001}";
const BRED              = "%F{009}";

const BOLD_BLUE         = "%F{027}";
const DARK_BLUE         = "%F{018}";
const DEEP_RED          = "%F{124}";
const STATICFLUX_BLUE   = "%F{039}";
const FOREST_GREEN      = "%F{106}";
const MAGENTA           = "%F{201}";
const PURPLE            = "%F{129}";
const GOLD              = "%F{142}";
const DARK_GRAY         = "%F{235}";
const MIDDLE_GRAY       = "%F{240}";
const LIGHT_GRAY        = "%F{252}";
const LIGHT_GRAY_BG     = "%K{252}";

/* default settings */

$header             = STATICFLUX_HEADER; escapeWhole($header);
$lside              = STATICFLUX_LSIDE;

$reset              = RESET;


$HAS_COMPLEXITY     = false;
$asciiArtColor      = GRAY;
$textBase           = GRAY;
$highlight          = MIDDLE_GRAY;
$defaultHostColor   = GREEN;
// $userColor          = BGREEN;
// $rootColor          = RED;
// $lsideTextColor     = CYAN;
// $topLineBorders     = LIGHT_GRAY;
// $bottomLineBorders  = LIGHT_GRAY;
// $IntelColor         = BOLD_BLUE;
// $AMDColor           = DEEP_RED;
// $cpuTypeColor       = LIGHT_GRAY;
// $coreThreadColor    = GRAY;
// $memTotalColor      = LIGHT_GRAY;
// $ramLabelColor      = GRAY;
$linesColor         = DARK_GRAY;
$spacingCount       = 3;
$spacer             = ' ';


/* theme definitions */

switch ($name) {
    case 'sfx':
    case 'staticflux':
        $HAS_COMPLEXITY     = true;
    case 'sfxl':
    case 'sfxlow':
        $header             = STATICFLUX_HEADER; escapeWhole($header);
        $asciiArtColor      = BLUE;
        break;

    case 'core':
        $HAS_COMPLEXITY     = true;
        $header             = staticfluxNewHeader('<·=·>', '033', 'core infrastructure / glen cove'); escapeWhole($header);
        $textBase           = DARK_GRAY;
        break;


    case 'aws':
        $HAS_COMPLEXITY     = true;
    case 'awsl':
        // $header             = STATICFLUX_AWS_HEADER; escapeWhole($header);
        $header             = staticfluxNewHeader('us-east-1', '142', 'aws ec2 / n virginia'); escapeWhole($header);
        $asciiArtColor      = GOLD;
        $textBase           = DARK_GRAY;
        break;

    case 'hetzner':
        $HAS_COMPLEXITY     = true;
        // $header             = STATICFLUX_HETZNER_HEADER; escapeWhole($header);
        $header             = staticfluxNewHeader('us-east-2', '106', 'hetzner / n virginia'); escapeWhole($header);
        $asciiArtColor      = FOREST_GREEN;
        $textBase           = DARK_GRAY;
        break;

    case 'do':
        $HAS_COMPLEXITY     = true;
        $header             = staticfluxNewHeader('us-east-4', '012', 'digitalocean / new york city'); escapeWhole($header);
        $textBase           = DARK_GRAY;
        break;

    case 'sean':
        $header             = SEAN_HEADER_2; escapeWhole($header);
        // $header             = makeHeader('sean', 'slant');
        $asciiArtColor      = BOLD_BLUE;
        break;

    case 'mc':
    case 'mimocad':
        // $header             = MIMOCAD_HEADER; escapeWhole($header);
        $header             = makeHeader('MimoCAD', 'slant');
        $asciiArtColor      = DARK_GRAY;
        break;

    case 'megan':
    case 'mh':
        $HAS_COMPLEXITY     = true;
        $header             = MEGAN_HEADER; escapeWhole($header);
        $asciiArtColor      = PURPLE;
        break;

    // case 'jess':
    //     // $header             = makeHeader('Slothy', 'weird');
    //     $header             = JESS_HEADER; escapeWhole($header);
    //     $asciiArtColor      = BCYAN;
    //     break;

    case 'test':
        $header             = SEAN_HEADER; escapeWhole($header);
        // $header             = makeHeader('Sean', 'slant');
        $asciiArtColor      = LIGHT_GRAY;
        $textBase           = MIDDLE_GRAY;
        $highlight          = BBLUE;
        break;

    case 'basic':
        break;

    case 'none':
        echo <<<sh
        export NEWTERMTYPE="{$name}"
        export NEWTERM="{$name}"

        sh;
        return;
        break;

    default:
        $AMDColor           = GRAY;
        $IntelColor         = GRAY;
        break;
}

$spacing = str_repeat($spacer, $spacingCount);
$spacingMinusOne = str_repeat($spacer, $spacingCount-1);
$spacingPlusOne = str_repeat($spacer, $spacingCount+1);

$string = <<<sh
#!/bin/zsh

sh;

$string .= <<<sh
newtermize() {
    LC_NUMERIC=en_US
    NEWTERMTYPE="{$name}"
    NEWTERM="{$name}"

    user="\$USER"
    host="\$HOSTNAME"

sh;

/* 
#WAN_IP="\$(dig +short myip.opendns.com @resolver1.opendns.com || printf '')"
#if [[ -z \$WAN_IP ]]; then
    WAN_IP="$(curl -s https://api.ipify.org)"
#fi
*/

if ($HAS_COMPLEXITY) {
    $string .= <<<sh
        LAN_IP="\$(ip route get 8.8.8.8 | awk '{for(i=1;i<=NF;i++)if(\$i=="src")print \$(i+1)}' | xargs)"
        WAN_IP="$(curl -s https://api.ipify.org)"

        if $(which lsb_release > /dev/null 2>&1); then
            LSB_I="$(lsb_release -si)"
            LSB_R="$(lsb_release -sr)"
                if [[ "$(lsb_release -sc)" == "n/a" ]]; then
                    LSB_C=""
                else
                    LSB_C="/{$highlight}$(lsb_release -sc)"
                fi
            OS_STRING="\$LSB_I {$highlight}\${LSB_R}{$textBase}\${LSB_C}{$textBase}"
        else
            source /etc/os-release
            OS_STRING="\${ID} \${BUILD_ID:-\${VERSION_ID}}"
        fi
        
        prompt=$(sudo -nv 2>&1)
        if [ $? -eq 0 ]; then
            SUDO_STAT=0
        elif echo \$prompt | grep -q '^sudo:'; then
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
        elif [[ \$SUDO_STAT -lt 2 ]]; then
            VIRT="$(sudo virt-what)"
            if [[ \$VIRT == "" ]]; then
                SYSTEM_STRING="metal"
            else
                SYSTEM_STRING="\$VIRT"
            fi
        else
            SYSTEM_STRING="Metal"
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

        all_cpu="\$(lscpu 2>&1)"

        cpu_name="\$(grep "Model name:" <<< "\$all_cpu" | cut -d':' -f2 | \
        sed -e 's/Processor//g' -e 's/[^ ]*-Core//g' -e 's/@.*$//g' -e 's/CPU//g' -e 's/(R)//g' -e 's/(TM)//g' \
        | xargs)"

        # count sockets
        sockets="\$(grep "Socket(s)" <<< \$all_cpu | cut -d':' -f2 | xargs)"
            # fix for "sockets" showing as '-' on RPi 5
            [[ \$sockets == '-' ]] && sockets=1
        # cores per socket
        cps="\$(grep "Core(s)" <<< "\$all_cpu" | cut -d':' -f2 | xargs)"
        # count cores total
        cores="\$(echo "\$sockets * \$cps" | bc)"
        # threads per core
        tpc="\$(grep "Thread(s) per" <<< "\$all_cpu" | cut -d':' -f2 | xargs)"
        # count threads total
        threads="\$(echo "\$cores * \$tpc" | bc)"

        MEMTOTALKB=\$(cat /proc/meminfo | grep MemTotal | tr -dc '0-9')
        if [ \$MEMTOTALKB -gt \$(expr 1024 \* 1024) ]; then
        MEMTOTAL="\$(printf "%'.0f\\n" \$(expr \$(expr MEMTOTALKB/1024/1024)+1)) GB"
        else
        MEMTOTAL="\$(printf "%'.0f\\n" \$(expr MEMTOTALKB/1024)+0) MB"
        fi

        longhostname="\$(hostname --long)"

    sh;
}
$string .= <<<sh
    if [[ $(id -u) -eq 0 ]]; then userColor="%F{001%}";
    else userColor="%F{010%}"; fi

    if [[ -z \${ZSHCOLOR} ]]; then hostColor="{$defaultHostColor}"
    else hostColor="%F{\${ZSHCOLOR}%}"; fi

    center() {
        cw="\${#1}"
        lw="\$(( \$(( \$(tput cols) - \${cw} )) / 2 ))"
        printf "%\${lw}s%\${cw}s\\n" "" "\$1"
    }

    lines=(
    $header
    )

    print -Pn "{$asciiArtColor}"

    echo "" # add space before the ascii art

    for i in \${lines[@]}; do
        echo -e "{$spacing}\${i}"
    done

    echo ""

sh;
if ($HAS_COMPLEXITY) {
    $string .= <<<sh
        print -Pn "{$textBase}"
            print -P "{$spacingPlusOne}{$highlight}\${longhostname}{$textBase} / {$highlight}\${SYSTEM_STRING}{$textBase} / {$highlight}\${ARCH_STRING}{$textBase}"

        if [[ \${WAN_IP} != \${LAN_IP} ]]; then
            print -P "{$spacingPlusOne}WAN {$highlight}\${WAN_IP}{$textBase} / LAN {$highlight}\${LAN_IP}{$textBase}"
        else
            print -P "{$spacingPlusOne}IP {$highlight}\${WAN_IP}{$textBase}"
        fi
            print -P "{$spacingPlusOne}{$highlight}\${cpu_name}{$textBase} / {$highlight}\${cores}c{$textBase}/{$highlight}\${threads}t{$textBase} / {$highlight}\${MEMTOTAL}{$textBase} RAM"

    sh;
}

$string .= <<<sh
    print -Pn "{$reset}"
}

if [[ -f $target_file ]]; then
    mod="$(date -r $target_file "+%s")"
    if [[ $(echo "$(date "+%s") - \$mod" | bc) -lt $file_timeout || $HAS_COMPLEXITY -eq 0 ]]; then
        cat $target_file
    else
        newtermize > $target_file && cat $target_file
    fi
else
    newtermize > $target_file && cat $target_file
fi

if [[ -f \$HOME/.purpose ]]; then
    print -P "{$highlight}    ─────────{$reset}"
    <\$HOME/.purpose while read line; do
        print -P "{$highlight}    \${line}{$reset}"
    done
fi
sh;

echo $string;