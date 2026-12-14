setopt PROMPT_SUBST
PROMPT='%F{green}%n%f@%F{blue}%m%f[%(?.%F{green}.%F{red})%?%f](%F{yellow}${${PWD#$HOME/}/#$HOME/~}%f)'$'\n''%# '

setopt autocd
unsetopt BEEP                 # no terminal bell

# --- history ---
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
[[ -d ${HISTFILE:h} ]] || mkdir -p ${HISTFILE:h}
HISTSIZE=100000
SAVEHIST=100000
setopt SHARE_HISTORY          # write immediately, share across open terminals
setopt EXTENDED_HISTORY       # save timestamps and durations
setopt HIST_IGNORE_ALL_DUPS   # drop older duplicate of a repeated command
setopt HIST_IGNORE_SPACE      # leading space = don't record
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY            # !! expansions are shown before running

export EDITOR='nvim'
export PATH="${PATH}:${HOME}/.scripts:${HOME}/.local/bin"

# --- completion ---
zmodload zsh/complist
autoload -Uz compinit && compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zcompdump"

zstyle ':completion:*' menu select                         # highlighted, navigable menu
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}      # color entries like ls
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'     # case-insensitive
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zcompcache"
zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'
zstyle ':completion:*' group-name ''                       # group matches by type
_comp_options+=(globdots)                                  # include dotfiles

bindkey -M menuselect '^[[Z' reverse-menu-complete         # shift-tab goes back

source <(fzf --zsh)

alias ls='ls --color=auto'
alias -g ...='../..'
alias -g ....='../../..'
alias -g .....='../../../..'
alias -g ......='../../../../..'

