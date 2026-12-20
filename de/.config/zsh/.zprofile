# /etc/zsh/zprofile sources /etc/profile.env, which resets PATH to the
# baselayout default and drops grabbit's profile. This runs after it, so put
# them back in front for login shells.
path=($HOME/.local/share/grabbit/bin $HOME/.local/bin $path)
typeset -U path
