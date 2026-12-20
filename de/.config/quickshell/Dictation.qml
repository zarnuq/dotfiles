pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

// The `dictate` IPC target, gated by the `dictate` feature flag. The work and
// the state the bar reads are in the Dictate singleton.
//
//   qs ipc call dictate toggle       batch take: start, or stop    (Super+y)
//   qs ipc call dictate toggleLive   live take: start, or stop     (Super+Shift+y)
//   qs ipc call dictate open         start a batch take
//   qs ipc call dictate hide         stop without copying (live has already typed)
Scope {
    id: root

    IpcHandler {
        target: "dictate"
        function toggle(): void     { Dictate.toggle(false); }
        function toggleLive(): void { Dictate.toggle(true); }
        function open(): void       { Dictate.start(false); }
        function hide(): void       { Dictate.cancel(); }
    }
}
