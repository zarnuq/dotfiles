# kbinbox (Kali tools, kbinboxctl) first, then nix and home-manager.
export PATH=/home/miles/.local/share/kbinbox/bin:/home/miles/.nix-profile/bin:/nix/var/nix/profiles/default/bin:/home/miles/.local/bin:/usr/local/bin:/usr/bin:/bin
# zsh completions installed per user (kbinboxctl).
fpath=($HOME/.local/share/zsh/site-functions $fpath)
# /etc/zsh/zshenv sources nix-daemon.sh (which sets __ETC_PROFILE_NIX_SOURCED=1
# and adds nix to PATH). Then /etc/zsh/zprofile sources /etc/profile.env, whose
# baselayout `export PATH=...` wipes nix out — and the nix.sh re-run later in
# zprofile self-skips because that guard var is still set. Clearing it here lets
# nix-daemon.sh actually re-run during zprofile and re-prepend nix AFTER the
# baselayout reset, so nix survives in login shells (tmux, ttys).
unset __ETC_PROFILE_NIX_SOURCED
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

# home-manager exports home.sessionVariables here, but this zsh isn't hm-managed
# and nothing else sources it — so those vars (e.g. OCL_ICD_VENDORS +
# RUSTICL_ENABLE, which give hashcat its OpenCL/rusticl GPU backend) never reach
# the shell. Source it so anything set via home.sessionVariables takes effect.
if [ -e "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh" ]; then
    . "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
fi
