# Agent desktop recipes

Read only the recipe the task needs. Take window ids, numbers and coordinates from your own output,
never from this page. Each Bash call is a fresh shell: start it with `export AGENT_DESK_AS=my-task`.

## How the desktop is set up

**Window manager.** agent-desk's own Reach config, not the user's: click-to-focus, no rules, and a
border on the focused window where it meets another. Binds: Super+1..9 (show), Super+Shift+1..9 (send), Super+Tab (terminal), Super+Shift+q
(close), Super+f / Super+Shift+f (float, fullscreen), Super+j/k (focus), Super+h/l/m/n (layout).
Every other chord reaches the app. `start --real-config` (after a `stop`) has the user's binds,
sloppy focus and window rules: only for testing Reach, or whether a host bind swallows an app's
chord.

**Shared with the host:** files, fonts, themes, app settings that live in files. **Not shared:**
display, input, clipboard, D-Bus, keyring, ssh agent, and settings changed through dconf (`gsettings
set` there ends with the session).

**Keys and text.** `key` takes XKB names and what people call them (`Ctrl`, `Return`, `esc`, `pgup`,
`plus`, `F5`), several chords in one call; `--repeat N`, `--delay MS`, `--hold MS` go before them. A
key no US keyboard has is refused. `key --down Shift` … `key --up Shift` brackets a pointer action;
what is held is let go after 5 s. `type` takes any text for local apps. X11 windows take US
characters only: for others `clip set -- TEXT`, then `key Ctrl+v`. "no window is on this desktop"
means the text went nowhere, or to a hidden window.

**OCR** confuses `l`, `1` and `I` and drops punctuation. Check exact strings on a cropped `shot`,
with `text` (kitty) or `controls`. `find-text` and `click --text` are for canvases and Qt apps; the
same text can be there twice (`--all`).

**Looks.** Start apps plainly (`run -- kitty`, `run -- nemo`): they take the user's theme.
`kitty --config NONE`, `GTK_THEME=…` or another `XDG_CONFIG_HOME` drop it, so use those only when
the test is about looks.

**Shells.** Don't start GUI apps from a shell in a private kitty: the user's zshrc points
`XDG_RUNTIME_DIR` back at the host. Use `run`, or `kitty zsh -f`.

## A document in LibreOffice

```sh
agent-desk run --wait-window libreoffice-calc --timeout 60 -- \
  libreoffice -env:UserInstallation=file:///tmp/lo-my-task --norestore --calc
agent-desk wait window 'Welcome to LibreOffice'    # a new profile's dialog; it can come after the main window
agent-desk press Close                  # nothing behind it works before
agent-desk do press C2 , type -- 'Total' , key Tab , type -- '=2*21' , key Return , key Ctrl+s , wait window Save
agent-desk fill Name=/tmp/sum.ods
agent-desk press Save
```

Under a new name or format: `key Ctrl+Shift+s`, `fill Name=/tmp/sum.csv`, `press Save`,
`press 'Use Text CSV Format'`, `press OK`. Then check the file itself (`cat`, or the XML recipe
below), not the window. `--writer` starts the same way. `--impress` asks twice: a template chooser
with two buttons `Close` (press one by its number), then a tip (`press OK`). Without a GUI to test,
`libreoffice --headless --convert-to pdf` is quicker.

## A terminal program

```sh
agent-desk run --wait-window kitty -- kitty --title my-tui btop    # prints PID and window
agent-desk do type -- 'make test' , key Return
agent-desk text PID --wait 'BUILD OK' --timeout 120      # exact text; exit 1 with the screen's end if it never comes
```

## Before and after, and two builds side by side

```sh
agent-desk shot /tmp/a.png
agent-desk press Apply
agent-desk wait-idle
agent-desk shot /tmp/b.png
agent-desk compare /tmp/a.png /tmp/b.png --mask 1700 0 220 30 --diff /tmp/d.png   # exit 1 and where

agent-desk -s old,new start --width 1280 --height 800
agent-desk -s old run -- ./app-old                       # and app-new in `new`
agent-desk -s old,new key Ctrl+n
agent-desk diff old new --timeout 5 --diff /tmp/d.png
agent-desk -s old,new stop
```

Light and dark: web pages with `browser start --scheme light|dark`, GTK 3 apps with
`run -- env GTK_THEME=Adwaita:light APP`.

## A video of it

`record start /tmp/demo.mp4`, act, `record stop`. It holds the desktop's pointer and everything
typed: never record while a password goes in.

## A browser's own pixels

For working a website use `agent-desk browser` (SKILL.md); `--binary zen-browser` and
`--binary chromium` take the same verbs. To test a browser window itself, or an app-mode window,
give it a profile of its own:

```sh
agent-desk run --wait-window chromium -- chromium --user-data-dir=/tmp/chr-my-task --no-first-run \
  --no-default-browser-check URL        # --app=URL windows: app id chrome-HOST__-Default
```

Serve local pages with `python3 -m http.server -b 127.0.0.1 PORT -d DIR` in the background, or open
the file: `browser open /tmp/page.html`.

## A remote console in a browser (VM labs, noVNC, Guacamole)

The console forwards physical keys and real Shift presses, never the character:

```sh
agent-desk click X Y                              # a quiet spot on the VM's screen
agent-desk type --keycodes -- 'cd ~/ca && ls -la'
agent-desk key Return
agent-desk find-text 'expected prompt' --timeout 300
agent-desk ocr --region X Y W H
```

- Single keys as Shift chords: `key Shift+grave`, not `key asciitilde`.
- A key can repeat in the VM when the connection stalls (`service` → `srrvice`). Keep commands
  short, put long values in variables, and read the screen before pressing Return.
- Clicking the page's own panels takes the keyboard from the console: click back on the VM first.
  A modal ("objective complete") swallows keys: look before typing.
- `wait-idle` never settles beside a running clock: give it `--region`.

## doc-works

The repo's suite does everything below for docx, xlsx and pptx:
`cd ~/Projects/DocWorks && npm run build && npm run test:gui`. It edits fresh copies in
`~/notes/doc-works-test/gui-<time>/`, checks the saved XML, and fails on uncaught errors.
`test_visual_baselines` compares with `~/.local/state/agent-desk/baselines/doc-works/`
(`UPDATE_BASELINES=1 npm run test:gui -- visual` accepts a change, theme changes included).

By hand:

```sh
agent-desk obsidian --plugin-dir ~/Projects/DocWorks
agent-desk obsidian-cli eval 'code=JSON.stringify({vault:app.vault.adapter.basePath,cd:app.vault.configDir,file:app.workspace.getActiveFile()?.path,view:app.workspace.activeLeaf.view.getViewType(),plugin:app.plugins.plugins["doc-works"]?.manifest.version})'
mkdir -p ~/notes/doc-works-test/agent && cp ~/Projects/DocWorks/tests/fixtures/sample.docx ~/notes/doc-works-test/agent/
agent-desk obsidian-reveal doc-works-test/agent/sample.docx   # prints X Y
agent-desk click X Y
agent-desk look /tmp/before.png
```

Expect vault `/home/miles/notes`, `configDir` `.obsidian-agent`, and view type `doc-works-docx-view`
before editing. Every launch copies the real `.obsidian` (never writes it), puts the built plugin in
the copy, and checks the override first (about 1 s); it does not build the plugin. After a
rebuild `obsidian-reload` is enough. What was copied: `~/.local/state/agent-desk/plugin-build.json`.
Use eval for setup and checks, not in place of the click being tested.

## Verify a saved .docx

Word splits text into runs, so join the `w:t` of each run and check its `w:rPr`. Poll: autosave
lands a moment after the edit. Is "Plain" bold?

```sh
/usr/bin/python3 - ~/notes/doc-works-test/agent/sample.docx Plain <<'PY'
import sys, time, zipfile, xml.etree.ElementTree as ET
W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
path, word = sys.argv[1], sys.argv[2]
for _ in range(40):
    try:
        body = ET.fromstring(zipfile.ZipFile(path).read('word/document.xml'))
    except (zipfile.BadZipFile, KeyError):  # mid-write
        time.sleep(.25); continue
    for r in body.iter(W + 'r'):
        text = ''.join(t.text or '' for t in r.iter(W + 't'))
        b = r.find(f'{W}rPr/{W}b')
        if word in text and b is not None and b.get(W + 'val', 'true') not in ('0', 'false'):
            print('bold:', repr(text)); sys.exit(0)
    time.sleep(.25)
sys.exit(f'{word!r} is not bold in the saved file')
PY
```

Slides are `ppt/slides/slideN.xml` (`a:t`), sheets `xl/worksheets/*.xml` with strings in
`xl/sharedStrings.xml`. `scripts/gui-test.py` has parsers for all three.

## When the user wants to watch or take over

`agent-desk view` opens agent-desk's own window on their desktop with a tab per session; `view
--control`, or Take over in it, pauses you and gives them the input. Hand back or `resume` returns
it. Only they do either. A read-only look (`status`, `shot`, `windows`) is fine while paused.

## Testing agent-desk itself

The suites are in its `CLAUDE.md`. Try a build beside the installed one with
`AGENT_DESK_RUNTIME=$XDG_RUNTIME_DIR/agent-desk-test`; a session keeps the build it started with.

## Troubleshooting

| Symptom | Do |
| --- | --- |
| `paused` | The user has control: wait |
| `claimed by NAME` | Another agent holds it: wait, or a session of your own |
| Typed text is missing | `windows`: `*` has the keys. `focus ID`, then again |
| "can't be used until the dialog … is answered" | Press one of the buttons it lists |
| `controls` "shows none" | The app exposes none (system Qt, some Electron): `look`, `click --text` |
| `type` arrives in a VM as `12345…` | `type --keycodes` |
| `wait-idle` "still changing" | A clock or animation: `--region` or `--window` |
| A link or file didn't open | On purpose: `opened` lists it |
| A shortcut does nothing in Obsidian | The user's hotkeys apply, and the quick switcher is off |
| An app is absent | `ps` for its exit code, `logs PID` for why |
| "stopped: river … crashed" | `start` again and redo the last step; `doctor` tells if the patched river is missing |
| Obsidian `configDir` is `.obsidian` | `stop` at once and report it |

Read the log line before naming a cause. Never repair a private endpoint by pointing a tool at a
host socket.
