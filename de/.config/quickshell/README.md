# quickshell

The whole desktop UI: bar, launcher, notifications, lock screen, clipboard,
music window, wallpaper. It runs as the runit user service `quickshell`:

```sh
SVDIR="$HOME/.local/sv" sv restart quickshell
```

Restart after editing a `.pragma library` JavaScript file; hot reload keeps the
cached library.

## Structure

- The launcher's file search uses `FileIndex.qml` for enumeration and lifecycle,
  and `FileSearch.js` for indexing and ranking.
- The music window hosts `MusicView.qml`, which composes `MusicHeader`,
  `MusicQueue`, `MusicStatusBar` and `MusicOverlay`. `MusicController.qml` owns
  selection, search, shortcuts and queue actions through an injected MPD client.
  Its incremental row model keeps queue edits from resetting the scroll position.

## Tests

```sh
tests/run.sh                 # lint, then every QML test (from the repo root)
tests/run.sh MusicController # one test case
```

The tests use synthetic file lists and a fake MPD client, so they need no
running desktop session or music server. `qmltestrunner` comes with Qt 6 (on
Gentoo, in `/usr/lib64/qt6/bin`).
