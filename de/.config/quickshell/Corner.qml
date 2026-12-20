pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick

// The top-right column shared by the agent-desk panel, the OSD and the
// notification popups. They are separate layer surfaces anchored to the same
// corner, so each one reads its top margin here instead of painting over the
// others: panel first, OSD under it, notifications under both. Kept out of
// NotificationService because referencing that singleton starts the
// notification server, and out of AgentDesktopState so a disabled agent desk is
// never built just to learn it isn't open.
Singleton {
    id: root

    readonly property real gap: Config.s(10)
    readonly property real cardWidth: Config.s(350)   // every card in the column (CornerCard)
    // Written by AgentDesktop.qml: height while open (else 0) and its output.
    property real panelHeight: 0
    property string panelOutput: ""
    // Written by Osd.qml: card height while shown (else 0), on every output.
    property real osdHeight: 0

    function panelSpace(output) {
        return root.panelHeight > 0 && root.panelOutput === output ? root.panelHeight + root.gap : 0;
    }
    function osdTop(output) { return root.gap + root.panelSpace(output); }
    function notificationsTop(output) {
        return root.osdTop(output) + (root.osdHeight > 0 ? root.osdHeight + root.gap : 0);
    }
}
