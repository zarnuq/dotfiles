# reach

reach is my window manager (source: https://github.com/zarnuq/reach). On Gentoo
it's packaged in the **zarnuq overlay**:

```
eselect repo add zarnuq git https://github.com/zarnuq/gentoo-overlay.git
emaint sync -r zarnuq
emerge -av gui-wm/reach
```

Config: `~/.config/reach/config.zon` (this directory, stowed); the ebuild also
installs a system default at `/etc/reach/config.zon`. Reload with `Super+Shift+r`.

## Monitors

Each arrangement is a file in `monitors/` (`desktop.zon`, `laptop.zon`,
`docked.zon`, ...). `monitors.zon` is a symlink to the one in use; it is
gitignored, so each machine keeps its own. To switch:

```
ln -sfn monitors/laptop.zon ~/.config/reach/monitors.zon
```

then `Super+Shift+r`.
