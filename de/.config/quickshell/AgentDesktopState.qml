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
