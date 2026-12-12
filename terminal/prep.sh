#!/bin/bash

## BEGIN VARIABLES ##

# Set installed packages here.
# Missing packages will be ignored.
PACKAGES="zsh ncdu pigz pbzip2 lzip plzip git vim htop wipe mcrypt openssl multitail virt-what"

## END VARIABLES, REMAINDER IS LIVE CODE ##

# This finds the current set terminal. If it is already set to zsh, we don't change it later..
CURRENT_TERM=$(cat /etc/passwd | grep $USER | cut -s -d: -f7 | grep -c "/zsh")

if $DEBUG; then echo "IN PREP.SH"; fi;
if $DEBUG; then echo "CHECK SUDO"; fi;
if [[ $(groups $USER | grep -c sudo) -ne 0 ]]; then
    if $DEBUG; then echo "SUDO TRUE"; fi;
    if [[ $(dpkg --list | grep -c zsh) -eq 0 || $(dpkg --list | grep -c ncdu) -eq 0 || $(dpkg --list | grep -c pigz) -eq 0 || $(dpkg --list | grep -c git) -eq 0 ]]; then
        if $DEBUG; then echo "INSTALL PACKAGES"; fi;
        # A fresh machine has no package lists yet: refresh them first.
        sudo apt-get update -q
        sudo apt-get --ignore-missing -y install $PACKAGES
    fi
    # Never point the login shell at nothing.
    if ! command -v zsh >/dev/null 2>&1; then
        echo "FATAL: zsh is not installed (see the package errors above); login shell unchanged."; return 1;
    fi
    if [[ $CURRENT_TERM -eq 1 ]]; then
        if $DEBUG; then echo "ALREADY ZSH, NOT CHANGING"; fi;
    else 
        if $DEBUG; then echo "SUDO CHSH"; fi;
        # sudo chsh -s $(which zsh) $USER
        sudo usermod -s $(which zsh) $USER
        wait
    fi
else
    if $DEBUG; then echo "SUDO FALSE"; fi;
    if [[ $(dpkg --list | grep -c zsh) -eq 0 || $(dpkg --list | grep -c ncdu) -eq 0 || $(dpkg --list | grep -c pigz) -eq 0 || $(dpkg --list | grep -c git) -eq 0 ]]; then
        echo "FATAL: Missing required packages and cannot continue."; return 1;
    fi
    if ! command -v zsh >/dev/null 2>&1; then
        echo "FATAL: zsh is not installed; login shell unchanged."; return 1;
    fi
    if [[ $CURRENT_TERM -eq 1 ]]; then
        if $DEBUG; then echo "ALREADY ZSH, NOT CHANGING"; fi;
    else 
        if $DEBUG; then echo "USER CHSH"; fi;
        chsh -s $(which zsh)
        wait
    fi
fi

if [[ ! -d "$HOME/.bin" ]]; then
    if $DEBUG; then echo "MKDIR ~/.bin"; fi;
    mkdir $HOME/.bin;
else
    if $DEBUG; then echo "EXISTS ~/.bin"; fi;
fi
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    if $DEBUG; then echo "INSTALL ~/.oh-my-zsh"; fi;
    export CHSH='no'
    export RUNZSH='no'
    export KEEP_ZSHRC='yes'
    curl -fsSL https://raw.githubusercontent.com/robbyrussell/oh-my-zsh/master/tools/install.sh | sh
    if $DEBUG; then echo "INSTALL zsh-256color"; fi;
    git clone https://github.com/chrissicool/zsh-256color "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-256color"
    else
        if $DEBUG; then echo "EXISTS ~/.oh-my-zsh"; fi;
fi
if $DEBUG; then echo "DONE PREP.SH"; fi;