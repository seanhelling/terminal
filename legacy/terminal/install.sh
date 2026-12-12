#!/bin/bash
export DEBUG=false;
DEFAULTZSHRC="standard"
DEFAULTNEWTERM="new/sfx"
DEFAULTTHEME="seanfive"
OPTIND=1
while getopts ":v" opt; do
  case $opt in
    v)
      export DEBUG=true;
      ;;
  esac
done
if $DEBUG; then echo "DELETE STALE FILES"; fi;
# rm -f /tmp/termupdate.sh && rm -f /tmp/prep.sh
if $DEBUG; then echo "GET PREP.SH"; fi;
curl -s https://api.seanhelling.com/sh/t/p -o /tmp/prep.sh ; chmod +x /tmp/prep.sh
if $DEBUG; then echo "GET TERMUPDATE.SH"; fi;
curl -s https://api.seanhelling.com/sh/t/u -o /tmp/termupdate.sh ; chmod +x /tmp/termupdate.sh
if $DEBUG; then echo "RUN PREP.SH"; fi;

source /tmp/prep.sh
source /tmp/termupdate.sh -n "$DEFAULTNEWTERM" -t "$DEFAULTTHEME" -z "$DEFAULTZSHRC"

if $DEBUG; then echo "DELETE INSTALLATION FILES"; fi;
rm -f /tmp/termupdate.sh && rm -f /tmp/prep.sh
if $DEBUG; then echo "RUN SHELLUPDATE INSTALLER"; fi;
curl -s https://api.seanhelling.com/sh/i | bash
if $DEBUG; then echo "DONE"; fi;
exec zsh