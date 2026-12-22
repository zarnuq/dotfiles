pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool panelOpen: false
    // Output name the panel opens on. Latched at open so it doesn't chase the
    // pointer while the panel is up.
    property string panelScreen: ""

    /// Open on `name`, or on the selected (focused) output when it's "".
    function openPanel(name): void {
        if (!name) {
            var all = Quickshell.screens;
            for (var i = 0; i < all.length; i++)
                if (Reach.selected(all[i].name)) { name = all[i].name; break; }
        }
        root.panelScreen = name || "";
        root.panelOpen = true;
    }

    function togglePanel(name): void {
        if (root.panelOpen) root.panelOpen = false;
        else root.openPanel(name);
    }

    readonly property var stopped: ({ running: false, paused: false, manual: false, windows: [] })
    property var status: root.stopped
    property string error: ""
    readonly property string readError: "Cannot read desktop status"
    readonly property string runtimePath: Quickshell.env("AGENT_DESK_RUNTIME") || Config.runtimeDir + "/agent-desk"
    readonly property string executable: Quickshell.env("AGENT_DESK_COMMAND") || Quickshell.env("HOME") + "/.local/bin/agent-desk"

    function run(args): void {
        if (action.running) return;
        root.error = "";
        action.command = [root.executable].concat(args);
        action.running = true;
    }

    // Start/stop/pause go out as notifications, so they pop up and land in the
    // menu's history like any other event. Nothing is announced until the
    // startup reads have settled (`armed`): the first event after a shell
    // (re)start can be a loadFailed before the real read, and treating that
    // as the baseline announced an already-running desktop as "Started".
    // status is reassigned on every 2 s reload, hence comparing the two flags
    // rather than reacting to the change itself.
    property var seen: null
    property bool armed: false
    // zq: a fixed settle delay; if a startup read can take longer, arm on
    // the first successful FileView load or loadFailed after the path is final.
    Timer { interval: 3000; running: true; onTriggered: root.armed = true }
    onStatusChanged: {
        var now = { running: !!root.status.running, paused: !!root.status.paused };
        var was = root.seen;
        root.seen = now;
        if (!was || !root.armed) return;
        var msg = now.running !== was.running ? (now.running ? "Started" : "Stopped")
                : now.running && now.paused !== was.paused ? (now.paused ? (root.status.manual ? "Paused, you have control" : "Paused") : "Resumed")
                : "";
        // The open panel already shows the change; a card under it said it twice.
        if (msg && !root.panelOpen) root.announce(msg);
    }

    // The notification carries the panel's buttons for the new state. notify-send
    // -A waits for the card to close and prints the chosen action's name, which
    // maps to agent-desk's arguments; dismissing or expiring prints nothing.
    // Detached, so a card left up doesn't hold anything in the shell.
    function announce(msg): void {
        var acts = !root.status.running ? ["-A", "start=Start"]
            : ["-A", "view=View", "-A", "control=Control",
               "-A", root.status.paused ? "resume=Resume" : "pause=Pause", "-A", "stop=Stop"];
        Quickshell.execDetached(["sh", "-c",
            'exe=$0 m=$1; shift\nk=$(notify-send -a "Agent desktop" "$@" "$m")\n'
            + 'case $k in\n'
            + '  view) exec "$exe" view ;;\n'
            + '  control) exec "$exe" view --control ;;\n'
            + '  start|stop|pause|resume) exec "$exe" "$k" ;;\n'
            + 'esac',
            root.executable, msg].concat(acts));
    }

    FileView {
        id: stateFile
        path: root.runtimePath + "/status.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.status = JSON.parse(stateFile.text());
                // Only the read error: an action's stderr stays until the next run().
                if (root.error === root.readError) root.error = "";
            } catch (e) {
                root.error = root.readError;
            }
        }
        onLoadFailed: root.status = root.stopped
    }

    // Also discovers a runtime directory created after the shell started.
    // FileView reads directly; no subprocess poll is needed.
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: stateFile.reload()
    }

    Process {
        id: action
        stderr: StdioCollector { onStreamFinished: root.error = text.trim() }
        onExited: stateFile.reload()
    }
}
