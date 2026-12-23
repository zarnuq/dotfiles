pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick

// The top-right column shared by the OSD and the notification popups. They are
// separate layer surfaces anchored to the same corner, so each one reads its top
// margin here instead of painting over the other: OSD first, notifications under
// it. Kept out of NotificationService because referencing that singleton starts
// the notification server.
Singleton {
    id: root

    readonly property real gap: Config.s(10)
    readonly property real cardWidth: Config.s(350)   // every card in the column (CornerCard)
    // Written by Osd.qml: card height while shown (else 0), on every output.
    property real osdHeight: 0

    function osdTop(output) { return root.gap; }
    function notificationsTop(output) {
        return root.osdTop(output) + (root.osdHeight > 0 ? root.osdHeight + root.gap : 0);
    }
}
