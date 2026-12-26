pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import ".."   // Theme, Config

// The picture of an agent-desktop window that drops down while its chip in the
// bar is hovered, refreshed about once a second. One per bar, outside the chip
// Repeater: that rebuilds its chips on every status write, which must not close
// it. It takes no input, so the pointer can't get stuck on it.
PopupWindow {
    id: root

    required property string runtime   // the shown session's runtime dir

    property int winId: -1             // hovered window, -1 for none
    property size winSize: Qt.size(1, 1)
    readonly property string wanted: root.winId < 0 ? "" : root.runtime + " " + root.winId
    property string shown: ""          // the `wanted` the current picture is of

    readonly property real fit: Math.min(Config.s(560) / winSize.width, Config.s(420) / winSize.height, 1)

    // A chip calls enter/leave. Leaving waits a moment, so a rebuilt chip under
    // a still pointer picks the hover up again before anything closes.
    function enter(item, win): void {
        leaving.stop();
        root.winSize = Qt.size(Math.max(1, win.width), Math.max(1, win.height));
        if (root.winId === win.id) return;
        root.anchor.rect.x = item.x;
        root.anchor.rect.width = item.width;
        root.anchor.rect.height = item.height;
        root.winId = win.id;
    }
    function leave(id): void {
        if (id === root.winId) leaving.restart();
    }

    // The desktop stopped while hovered.
    Component.onDestruction: shot.clean()

    Timer { id: leaving; interval: 200; onTriggered: root.winId = -1 }

    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.adjustment: PopupAdjustment.Slide
    color: "transparent"
    mask: Region {}
    implicitWidth: Math.max(1, Math.round(winSize.width * fit)) + 2
    implicitHeight: Math.max(1, Math.round(winSize.height * fit)) + 2
    // Only once there is a picture: an empty box would flash first.
    visible: root.wanted !== "" && root.shown === root.wanted

    onWantedChanged: {
        again.stop();
        if (root.wanted === "") {
            root.shown = "";
            picture.source = "";
        }
        // A capture still running for another window goes on from onExited.
        root.capture();
    }

    function capture(): void {
        if (shot.running) return;
        if (root.wanted === "") {
            shot.clean(); // it ended while a capture was still being written
            return;
        }
        shot.of = root.wanted;
        shot.turn = 1 - shot.turn;
        shot.command = ["python3", Quickshell.shellDir + "/scripts/agent-window.py",
            root.runtime, String(root.winId), shot.path];
        shot.running = true;
    }

    Timer { id: again; interval: 900; onTriggered: root.capture() }

    Process {
        id: shot
        property string of: ""
        // Two files in turn: Image only reloads when its source changes.
        property int turn: 0
        readonly property string stem: Config.runtimeDir + "/quickshell-agent-window-"
            + (root.screen ? root.screen.name : "") + "-"
        readonly property string path: stem + turn + ".ppm"
        // Several MB each, in tmpfs.
        function clean(): void { Quickshell.execDetached(["rm", "-f", stem + "0.ppm", stem + "1.ppm"]); }
        onExited: code => {
            if (shot.of !== root.wanted) {
                root.capture();
                return;
            }
            if (code === 0) {
                picture.source = "file://" + shot.path;
                root.shown = shot.of;
            }
            again.restart();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.base
        border.color: Theme.surface1
        border.width: 1

        Image {
            id: picture
            anchors.fill: parent
            anchors.margins: 1
            cache: false
            // Scaled once on load, smoothly; the software renderer then only blits.
            sourceSize.width: width
            sourceSize.height: height
        }
    }
}
