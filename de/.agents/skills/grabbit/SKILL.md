---
name: grabbit
description: Use when installing, removing, updating or locating a user-level tool on this machine outside Portage (GitHub releases, npm, PyPI, cargo, feeds, AppImages, Flatpak, the Arch/AUR and Kali environments), editing ~/.config/grabbit/packages.yaml, or when a command resolves to the wrong provider.
---

# grabbit

grabbit is this machine's user-level package manager, after Portage. Manifest: `~/.config/grabbit/packages.yaml` (stowed from `~/dotfiles/de/.config/grabbit`, with `grabbit.lock`). Store and profile: `~/.local/share/grabbit`, commands in `~/.local/share/grabbit/bin`. Source: `~/Projects/grabbit`. The reference is `~/Projects/grabbit/docs/` (Configuration, Environments, Commands, Modules): read the page before writing a key you haven't seen in `packages.yaml`.

## Workflow

1. Find it: `grabbit search QUERY` (every source and environment repo), `grabbit env NAME search CMD` (which env package ships a command), `grabbit why CMD` (who provides it now).
2. Change the manifest: `grabbit add SOURCE:NAME` adds an entry, keeps the comments and syncs. For anything else (`bin:`, `testcmd`, `raw:`, pins, removals) edit `packages.yaml` with the edit tool. Never edit `grabbit.lock` by hand.
3. Preview: `grabbit sync --dry-run` (local state, no downloads, no writes). For new env packages, `grabbit env NAME plan PKG...` shows the dependencies they pull in.
4. Apply: `grabbit sync`. It installs plain packages and rebuilds every environment whose config changed, as a new generation that must pass its `testcmd`s. No separate `env switch` is needed.
5. Check: `grabbit why CMD`, then run the command. `grabbit doctor` when links, the raw helper or the store look wrong.

`sync`, `update`, `add` and env builds write the store and the lock, and `update` moves versions: run them when the user asked for the change. `search`, `why`, `doctor`, `check`, `sync --dry-run`, `env NAME list|diff|plan|search` are read-only.

## Rules that surprise

- An environment never exports a command the host has in `/usr/bin`, `/bin`, `/usr/sbin` or `/sbin`, unless it is the package's own name or listed under its `bin:`. To make the env's copy win: `netcat-openbsd: { bin: [nc] }`. Renames work in envs too: `certipy-ad: { bin: { certipy: certipy-ad } }`.
- To run an env's command once, whatever is exported: `grabbit env kali run -- nmap -sT 10.129.1.1`. It returns the command's exit status.
- Commands needing raw sockets, monitor mode or low ports (nmap `-sS`/`-O`, tcpdump, responder) go in the env's `raw: [...]` list.
- Settings shared by every env go in the top-level `defaults:` block. An env section's own value beats `defaults:`, which beats its `module:`.
- `display:` and `gpu:` default to `auto`. Qt Wayland plugins, qt6ct and OpenCL drivers are added per host; don't list them as packages.
- Undo an env change: `grabbit env NAME rollback [N]`. List generations: `grabbit env NAME list`.
- Elevation for the raw helper's install is `doas` and needs the user's OK for that exact command.

## Example

Use Kali's `dig` over the host's:

```yaml
kali:
  packages:
    bind9-dnsutils: { bin: [dig], testcmd: dig -v }
```

```zsh
grabbit sync --dry-run && grabbit sync && grabbit why dig
```
