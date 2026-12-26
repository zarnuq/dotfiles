pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    /// Opens the pane on the shown session. It is one window for all sessions: a
    /// second launch exits, and the open one reads the tab it should show from
    /// pane.show (written here because the launch itself never asks for main).
    /// With a window id, that window is focused first, as the person (see
    /// closeWindow), which also switches the session to its desktop.
    function openPane(id): void {
        Quickshell.execDetached(["sh", "-c",
            'if [ -n "$2" ]; then\n'
            + '  out=$(env -u AGENT_DESK_CLAIM AGENT_DESK_AS_USER=1 "$0" -s "$1" focus "$2" 2>&1) || '
            + 'notify-send -a "Agent desktop" -- "Focus failed" "$out"\n'
            + 'fi\n'
            + '[ -d "$3" ] && printf %s "$1" > "$3/pane.show"\n'
            + 'exec "$0" -s "$1" pane',
            root.executable, root.shownName, id === undefined ? "" : String(id), root.runtimePath]);
    }

    readonly property var stopped: ({ running: false, paused: false, manual: false, windows: [] })
    property var status: root.stopped
    property string error: ""

    // The session the bar shows: the tab last open in the pane, which records it
    // in pane.json. Main when that one isn't running, or with a pane too old to
    // say. `status` stays main's: the notifications below are about main.
    property string paneSession: "main"
    property var paneStatus: root.stopped
    readonly property bool showsPane: root.paneSession !== "main" && !!root.paneStatus.running
    readonly property string shownName: root.showsPane ? root.paneSession : "main"
    readonly property var shown: root.showsPane ? root.paneStatus : root.status
    readonly property string shownRuntime: root.runtimePath + (root.showsPane ? "/sessions/" + root.paneSession : "")
    // Ids are per session, so what is closing is keyed by both.
    function closingKey(id): string { return root.shownName + " " + id; }

    readonly property string readError: "Cannot read desktop status"
    readonly property string runtimePath: Quickshell.env("AGENT_DESK_RUNTIME") || Config.runtimeDir + "/agent-desk"
    // grabbit installs it (zarnuq/agent-desk); the shell's PATH may lack grabbit's bin.
    readonly property string executable: Quickshell.env("AGENT_DESK_COMMAND") || Quickshell.env("HOME") + "/.local/share/grabbit/bin/agent-desk"

    function run(args): void {
        if (action.running) return;
        root.error = "";
        action.command = [root.executable].concat(args);
        action.running = true;
    }

    /// Close one of its windows as the person (the bar's ×). AGENT_DESK_AS_USER
    /// is what the pane's runner sends: the supervisor takes close from the user
    /// even while the agent has claimed the desktop, and logs it as "you".
    /// Detached, one process per click, so a second × right after the first
    /// isn't dropped; a failure (window already gone, desktop stopped) comes
    /// back as a notification. The id is marked `closing` at once so the bar
    /// can dim it before the status file catches up.
    function closeWindow(id): void {
        var c = Object.assign({}, root.closing);
        c[root.closingKey(id)] = Date.now();
        root.closing = c;
        Quickshell.execDetached(["sh", "-c",
            'out=$(env -u AGENT_DESK_CLAIM AGENT_DESK_AS_USER=1 "$0" -s "$2" close "$1" 2>&1) || '
            + 'notify-send -a "Agent desktop" -- "Close failed" "$out"',
            root.executable, String(id), root.shownName]);
    }

    // closingKey -> when its close was asked. Dropped once the window leaves the
    // shown session, or after 5 s (an app that asked to confirm, or refused).
    property var closing: ({})
    Timer {
        interval: 1000
        repeat: true
        running: Object.keys(root.closing).length > 0
        onTriggered: {
            var live = (root.shown.windows || []).map(w => root.closingKey(w.id));
            var c = {};
            for (var key in root.closing)
                if (live.indexOf(key) !== -1 && Date.now() - root.closing[key] < 5000)
                    c[key] = root.closing[key];
            root.closing = c;
        }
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
        if (msg) root.announce(msg);
    }

    // The notification carries the pane's controls for the new state. notify-send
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
            + '  view) exec "$exe" pane ;;\n'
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

    FileView {
        id: paneFile
        path: root.runtimePath + "/pane.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var name = "";
            try { name = JSON.parse(paneFile.text()).session; } catch (e) {}
            name = /^[a-z0-9_][a-z0-9_-]{0,23}$/.test(name) ? name : "main";
            if (name === root.paneSession) return;
            root.paneStatus = root.stopped; // never the old session's windows under the new name
            root.paneSession = name;
        }
        onLoadFailed: root.paneSession = "main"
    }

    FileView {
        id: paneStateFile
        path: root.paneSession === "main" ? "" : root.runtimePath + "/sessions/" + root.paneSession + "/status.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { root.paneStatus = JSON.parse(paneStateFile.text()); } catch (e) {}
        }
        onLoadFailed: root.paneStatus = root.stopped
    }

    // Also discovers a runtime directory created after the shell started.
    // FileView reads directly; no subprocess poll is needed.
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stateFile.reload();
            paneFile.reload();
            if (root.paneSession !== "main") paneStateFile.reload();
        }
    }

    Process {
        id: action
        stderr: StdioCollector { onStreamFinished: root.error = text.trim() }
        onExited: stateFile.reload()
    }
}
