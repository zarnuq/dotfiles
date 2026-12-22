# My dotfiles

Gentoo + runit, Wayland on my own window manager (reach) with a quickshell desktop.
Catppuccin Mocha everywhere.

## Gallery

![Alt text](./screenshots/rice1.png)
![Alt text](./screenshots/rice2.png)
![Alt text](./screenshots/rice3.png)

## Configured applications

- btop
- fastfetch
- grabbit (user tools and distro environments, `~/.config/grabbit/packages.yaml`)
- gtk themes
- kitty
- kvantum
- mpd
- nvim
- pipewire + wireplumber (16-band EQ sinks)
- qt themes
- quickshell (bar, widgets, launcher, clipboard, lock screen, notifications, wallpaper)
- reach (personal wm)
- tmux
- xdg-desktop-portal
- yazi
- zen-browser theme
- zsh (zplug, zhimmer, vi-mode)

## Install

```
cd ~
git clone https://github.com/zarnuq/dotfiles.git
cd dotfiles
stow de
grabbit sync
```

`stow -D de` removes the symlinks. Packages come from Portage first, then
grabbit for release binaries, npm/pypi
tools and the Arch and Kali environments.

## More

- [reach](de/.config/reach/README.md): installing the WM, monitor layouts
- [quickshell](de/.config/quickshell/README.md): structure and tests
