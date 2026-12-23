pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

// The agent desktop's surface is its own window, `agent-desk pane` (view, take
// over, runner, history, logs). This only keeps the IPC target, so a keybind or
// script can open it.
Scope {
    id: root

    IpcHandler {
        target: "agentdesk"
        function toggle(): void { AgentDesktopState.openPane(); }
        // The pane is an app window Reach manages; there is nothing to hide here.
        function hide(): void {}
        function open(): void { AgentDesktopState.openPane(); }
    }
}
