#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '
# Custom App Launcher (The Bulletproof Way)
open() {
    nohup "$@" </dev/null >/dev/null 2>&1 & disown
}
# Display system specs on launch
# fastfetch --logo-color-1 "green" --logo-color-2 "white"
export PATH=~/.npm-global/bin:$PATH


# Added by Antigravity CLI installer
export PATH="$HOME/.local/bin:$PATH"
. "$HOME/.cargo/env"
