pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import ".."   // Theme, Config, Txt

// A window's app icon, or — when nothing resolves — the first letter of its
// app_id (else title) in a small box, so a window never renders blank. `win`
// is a reach window object ({ appId, title, … }): the taskbar's, or one from
// the agent desktop's status file, which has the same shape.
Item {
    id: root

    required property var win
    required property color fg
    property int size: Config.s(16)

    width: root.size
    height: root.size

    // App icon path for an app_id, or "" for none. Reading
    // DesktopEntries.applications.values makes the binding that calls this
    // re-run when the asynchronous .desktop scan lands (see notes/Launcher.md);
    // without it a hot reload would leave every icon on the letter fallback.
    function iconFor(appId) {
        void DesktopEntries.applications.values;
        if (!appId)
            return "";
        var entry = DesktopEntries.heuristicLookup(appId);
        var path = entry && entry.icon ? Quickshell.iconPath(entry.icon, true) : "";
        return path !== "" ? path : Quickshell.iconPath(appId, true);
    }

    Image {
        id: img
        anchors.fill: parent
        visible: img.source != "" && img.status !== Image.Error
        sourceSize.width: root.size
        sourceSize.height: root.size
        fillMode: Image.PreserveAspectFit
        source: root.iconFor(root.win.appId)
    }

    Rectangle {
        visible: !img.visible
        anchors.centerIn: parent
        width: root.size - Config.s(2)
        height: width
        color: "transparent"
        border.width: Config.s(1)
        border.color: root.fg

        Txt {
            anchors.centerIn: parent
            text: (root.win.appId || root.win.title || "?").charAt(0).toUpperCase()
            color: root.fg
            font.pixelSize: Math.round(root.size * 0.6)
        }
    }
}
