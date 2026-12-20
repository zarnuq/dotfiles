pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io

// ─────────────────────────────────────────────────────────────────────────
//  The switchboard.  Every feature of the shell is listed once, here, and
//  turned on or off from the settings menu (Super+Shift+Escape / `qs ipc call
//  settings toggle`) — not by editing this file.
//
//  Which features are OFF is per-machine state kept OUTSIDE the repo, in
//  ~/.local/state/quickshell/features.json, so one stowed config serves every
//  box and each keeps its own set. Anything absent from that file is ON: a
//  fresh machine gets the whole shell, and the file only ever records what you
//  turned off. Delete it to get everything back.
//
//  shell.qml gates each feature with LazyLoader.active = Config.on("<key>"),
//  so a disabled part is never built — zero RAM, no daemons — and toggling one
//  builds or tears it down live, without restarting qs.
//
//  ADDING A FEATURE: one entry in `features` below, one LazyLoader line in
//  shell.qml. The menu is generated from this list, so there is no second
//  place to update.
// ─────────────────────────────────────────────────────────────────────────
Singleton {
    id: root

    // Which machine are we on? These dotfiles are shared between the desktop
    // (multi-monitor; mainScreen is its middle one) and the laptop (eDP-1 only),
    // so every "where do widgets go / how big are they" decision keys off
    // whether mainScreen is actually connected.
    property string mainScreen: "DP-2"

    /// The output with this name, or null if it isn't connected.
    // "Which monitor?" was asked from four places — the widget card's pin, the
    // picker's fallback, the notification popups' pin, and onLaptop itself —
    // and every one of them walked Quickshell.screens with its own loop.
    function screen(name) {
        var all = Quickshell.screens;
        for (var i = 0; i < all.length; i++)
            if (all[i].name === name) return all[i];
        return null;
    }

    /// The output widgets pin themselves to: the main screen when it's there,
    /// else whatever the first one is. Three files spelled this chain out.
    readonly property var pinScreen: root.screen(root.mainScreen)
                                     || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    readonly property bool onLaptop: root.screen(mainScreen) === null

    /// Connected outputs numbered left to right (ties top-down) — display 1 is
    /// displays[0]. Super+S 1–3 capture by it and the Displays window's Identify
    /// paints it on each head, so the two can't disagree about which is "2".
    /// Position rather than name so the numbers mean the same on every machine.
    readonly property var displays: {
        var all = [];
        for (var i = 0; i < Quickshell.screens.length; i++) all.push(Quickshell.screens[i]);
        return all.sort(function (a, b) { return a.x - b.x || a.y - b.y; });
    }
    /// 1-based display number for an output name, or 0 if it isn't connected.
    function displayNumber(name) {
        for (var i = 0; i < root.displays.length; i++)
            if (root.displays[i].name === name) return i + 1;
        return 0;
    }

    // The shell's one scale factor: the laptop's smaller panel gets everything
    // at 0.85, the desktop at 1.0. Widget applies it to its own children, and
    // the surfaces that aren't Widgets (bar, OSD, pickers) each used to carry a
    // private copy of exactly these two lines.
    readonly property real scale: root.onLaptop ? 0.85 : 1.0
    function s(n) { return Math.round(n * root.scale); }

    // The catalogue, in menu order. `group` only sets the headings.
    // The settings menu itself is deliberately absent: it is always built, or
    // turning it off would leave no way to turn anything back on.
    readonly property var features: [
        { key: "agentDesktop",        group: "Session",     label: "Agent desktop" },
        { key: "wallpaper",           group: "Background",  label: "Wallpaper" },
        { key: "wallpaperPicker",     group: "Background",  label: "Wallpaper picker" },
        { key: "themeMenu",           group: "Background",  label: "Palette menu (Mocha / wallpaper)" },

        { key: "notificationPopups",  group: "Notifications", label: "Popups (D-Bus server)" },
        { key: "notificationHistory", group: "Notifications", label: "History + DND menu" },

        { key: "osd",                 group: "Feedback",    label: "OSD (volume/mic/brightness)" },
        { key: "trackNotify",         group: "Feedback",    label: "Track change notification" },
        { key: "spotlight",           group: "Feedback",    label: "Cursor spotlight (shake)" },

        { key: "session",             group: "Session",     label: "Lock screen + idle lock" },
        { key: "clipboard",           group: "Session",     label: "Clipboard watchers" },
        { key: "clipboardPicker",     group: "Session",     label: "Clipboard picker" },
        { key: "launcher",            group: "Session",     label: "App launcher" },
        { key: "audio",               group: "Session",     label: "Audio mixer" },
        { key: "network",             group: "Session",     label: "Network menu" },
        { key: "bluetooth",           group: "Session",     label: "Bluetooth menu" },
        { key: "drives",              group: "Session",     label: "Removable drives" },
        { key: "processes",           group: "Session",     label: "Process killer" },
        { key: "tmux",                group: "Session",     label: "tmux sessions" },
        { key: "music",               group: "Session",     label: "Music player" },
        { key: "monitors",            group: "Session",     label: "Display configurator" },
        { key: "powermode",           group: "Session",     label: "Power modes (laptop)" },
        { key: "screenshot",          group: "Session",     label: "Screenshots" },
        { key: "dictate",             group: "Session",     label: "Dictation (whisper, Super+y)" },
        { key: "keybinds",            group: "Session",     label: "Keybind cheatsheet" },

        { key: "bar",                 group: "Panel",       label: "Status bar" },
        { key: "cpuGraph",            group: "Panel",       label: "Usage + network" },
        { key: "mpd",                 group: "Panel",       label: "Now playing" },
        { key: "calendar",            group: "Panel",       label: "Calendar agenda" },
        { key: "brightness",          group: "Panel",       label: "Brightness" },
        { key: "aiUsage",             group: "Panel",       label: "Claude / Codex / agy / Kiro usage" },
        { key: "syncthing",           group: "Panel",       label: "Syncthing status" },
        { key: "habits",              group: "Panel",       label: "Obsidian habits" },
        { key: "tray",                group: "Panel",       label: "System tray" }
    ]

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")
    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")
    readonly property string stateDir: stateHome + "/quickshell"
    readonly property string statePath: stateDir + "/features.json"
    // Sockets and throwaway files (reach.sock, capture/annotate PNGs).
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    // Only the OFF switches are stored, so the file reads as a list of what
    // this machine doesn't want. In memory it's the same shape: absent = on.
    //
    // An initial binding rather than Component.onCompleted: the first thing to
    // touch this singleton is shell.qml's `active:` binding, and onCompleted
    // would run *after* that read — every disabled widget would be built and
    // then immediately torn down. As a binding the file is parsed during the
    // first read, so the very first answer is already the right one. Writing
    // through setEnabled() replaces the binding for good, which is what we want:
    // the menu owns the value from then on and setText() (async — text() lags a
    // tick) can never fight it.
    property var overrides: {
        var t = stateFile.text();
        if (!t) return ({});
        try {
            var parsed = JSON.parse(t);
            if (parsed && typeof parsed === "object") return parsed;
        } catch (e) {
            // A corrupt file must not take the shell down with it: fall back to
            // everything-on, which is also what a missing file means.
            console.warn("Config: ignoring unparseable " + root.statePath + ": " + e);
        }
        return ({});
    }

    function on(key) { return root.overrides[key] !== false; }

    function setEnabled(key, enabled): void {
        // A fresh object, not a mutation: QML notifies on assignment only, and
        // every LazyLoader in shell.qml is watching this property.
        var next = {};
        for (var k in root.overrides) next[k] = root.overrides[k];
        if (enabled) delete next[key];
        else next[key] = false;

        root.overrides = next;
        stateFile.setText(JSON.stringify(next, null, 2) + "\n");
    }

    function toggle(key): void { root.setEnabled(key, !root.on(key)); }

    // blockLoading: shell.qml reads these flags in the same frame it builds, so
    // an async read would build every widget and then tear the disabled ones
    // straight back down. printErrors: a missing file is the normal first-run
    // state, not an error — text() returns "" and everything stays on, and the
    // parent directory is created by the first write.
    // (Hand-edits to the file land on the next start or QML reload.)
    FileView {
        id: stateFile
        path: root.statePath
        blockLoading: true
        printErrors: false
        atomicWrites: true
    }

    // Only the laptop has BAT0. Probed once at startup (blockLoading, so the
    // binding has a real answer by the time shell.qml reads it) — the desktop
    // then never builds the widget at all rather than building it and hiding
    // it, which is what every flag here buys you.
    FileView { id: batteryProbe; path: "/sys/class/power_supply/BAT0/capacity"; blockLoading: true; printErrors: false }
    readonly property bool batteryPresent: batteryProbe.text().trim().length > 0

    // Bottom-right stack (battery, syncthing, AI usage). Syncthing sizes itself to
    // its rows, so it publishes its height here for the card above it; 0 when off.
    property real syncthingHeight: 0
}
