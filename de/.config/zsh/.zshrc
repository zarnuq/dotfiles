export XDG_RUNTIME_DIR="/run/user/$(id -u)"
#ALIASES
alias wget='wget --hsts-file="$XDG_DATA_HOME/wget-hsts"'
alias gs='git status -s'
alias gac='git add .; git commit -m'
alias gp='git push'
alias gl='git pull'
alias ip='ip -c'
alias ls='ls --color=auto'
alias ll='ls -l --color=auto'
alias grep='grep --color=auto'
alias pickcolor='grim -g "$(slurp -p)" -t ppm - | convert - -format "%[pixel:p{0,0}]" txt:-'
alias zshrc='nvim $ZDOTDIR/.zshrc'
alias ff='fastfetch'
alias larp='fastfetch'
alias ta='tmux attach-session -t'
alias esync='doas emaint sync -A'
alias eworld='doas emerge -avuDN @world'
alias nixup='nix flake update --flake ~/.config/home-manager && home-manager switch --flake ~/.config/home-manager#miles'
alias nixgc='nix-collect-garbage -d && nix store optimise'
alias pyserver='python -m http.server'
alias c='claude --dangerously-skip-permissions'
alias cr='claude --dangerously-skip-permissions --resume'
alias x='codex'
alias :q='exit'

function y() {
  local tmp="$(mktemp -t "lazi-cwd.XXXXXX")" cwd
  lazi "$@" --cwd-file="$tmp"
  if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
    cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

#CONFIG
_comp_options+=(globdots)
HISTFILE=$ZDOTDIR/zsh_history
HISTSIZE=1000000
SAVEHIST=1000000
setopt INC_APPEND_HISTORY

#PLUGINS
if [[ ! -f $HOME/.local/share/zplug/init.zsh ]]; then
    curl -sL --proto-redir -all,https \
        https://raw.githubusercontent.com/zplug/installer/master/installer.zsh | zsh
fi
source $ZPLUG_HOME/init.zsh
zstyle ':zhimmer:*' sources history alias command file git-branch zoxide
zstyle ':zhimmer:*' prompt yes
zstyle ':zhimmer:*' vi yes
# theme-set's render of the palette; a missing file keeps zhimmer's defaults.
zstyle ':zhimmer:*' theme-file "${XDG_STATE_HOME:-$HOME/.local/state}/theme/zhimmer.zsh"
zplug "$HOME/Projects/zhimmer", from:local, use:"zhimmer.plugin.zsh", defer:2
zplug "zsh-users/zsh-syntax-highlighting"
if ! zplug check --verbose; then
    zplug install
fi
zplug load

HISTORY_IGNORE='(ls|cd|pwd|exit)'
# Expanded now, after zhimmer loaded its theme file: overlay0 from the palette.
RPROMPT="%F{${ZHIMMER_HEADER_COLOR:-#6c7086}}%D{%H:%M:%S}%f"
export MANPAGER="nvim +Man!"
bindkey -r '^R'
bindkey -M emacs -r '^R'
bindkey -M viins -r '^R'
bindkey -M vicmd '^R' redo
# Shift+Enter (kitty sends ^[[13;2u, see kitty.conf): a newline, not accept-line.
_newline() { LBUFFER+=$'\n' }
zle -N _newline
bindkey -M viins '^[[13;2u' _newline
bindkey -M emacs '^[[13;2u' _newline


[[ -r "$HOME/.local/bin/env" ]] && . "$HOME/.local/bin/env"
