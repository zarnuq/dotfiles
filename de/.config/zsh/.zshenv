# grabbit's profile (~/.local/share/grabbit/bin: its tools and every environment's commands) first.
export PATH=/home/miles/.local/share/grabbit/bin:/home/miles/.local/bin:/usr/local/bin:/usr/bin:/bin
# zsh completions installed per user.
fpath=($HOME/.local/share/zsh/site-functions $fpath)
export XDG_CACHE_HOME=$HOME/.cache
export XDG_CONFIG_HOME=$HOME/.config
export XDG_DATA_HOME=$HOME/.local/share
export XDG_STATE_HOME=$HOME/.local/state
export ZDOTDIR=$XDG_CONFIG_HOME/zsh
export HISTFILE=$ZDOTDIR/zsh_history
export EDITOR=nvim
export BROWSER=zen-browser
export ZPLUG_HOME=$XDG_DATA_HOME/zplug
export PULSE_COOKIE=$XDG_CONFIG_HOME/pulse/cookie
