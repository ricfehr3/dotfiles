setopt PROMPT_SUBST
PROMPT='%F{green}%n%f@%F{blue}%m%f[%(?.%F{green}.%F{red})%?%f](%F{yellow}${${PWD#$HOME/}/#$HOME/~}%f)'$'\n''%# '

setopt autocd

export EDITOR='nvim'
export PATH="${PATH}:${HOME}/.scripts:${HOME}/.local/bin"

source <(fzf --zsh)

alias ls='ls --color=auto'
alias -g ...='../..'
alias -g ....='../../..'
alias -g .....='../../../..'
alias -g ......='../../../../..'

