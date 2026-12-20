pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick

// Transient indicator for volume / mic / brightness / default-sink changes.
//
// The gap it fills: the only feedback for Alt+Up/Down (volume), Alt+Left/Right
// (mic) and Super+Alt+Left/Right (brightness) was reach's status bar, which
// lives on one monitor — press a key while looking at another and nothing
// visibly happened. Alt+[ (flip.sh) was worse: it cycles the default sink
// blind, so the only way to learn where audio went was to play something.
//
// Drawn on EVERY output, not the focused one. reach exposes no IPC naming the
// focused monitor, and the pointer-containment trick Picker.qml uses needs a
// full-screen surface — which would swallow clicks the whole time it's mapped.
// Each window here is only as big as the indicator and only mapped while shown,
// so it never eats input.
//
// Nothing polls: volume/mic ride the Volume singleton's properties (Pipewire's
// own signals underneath), brightness is a property change on the Reach
// singleton (reach owns gamma since gamma.zig; wl-gammarelay-rs must NOT run),
// and the sink label falls out of Volume.sink changing identity.
Scope {
    id: root

    function s(n) { return Config.s(n); }

    property string title: ""      // card header, like a notification's app name
    property string icon: ""
    property string label: ""      // sink mode: shown instead of the bar
    property int level: 0
    property bool muted: false
    property bool showBar: true
    property bool shown: false

    // Pipewire delivers initial values as it binds the nodes, and reach's socket
    // hands us the current brightness the moment we connect; without this the
    // shell would flash an OSD every start and every config reload.
    property bool ready: false
    Timer { interval: 1500; running: true; onTriggered: root.ready = true }

    Timer { id: linger; interval: 1600; onTriggered: root.shown = false }

    // Switching sinks changes the volume too. Without this the volume OSD would
    // paint over the sink name in the same frame you asked for it.
    property bool sinkGuard: false
    Timer { id: guard; interval: 500; onTriggered: root.sinkGuard = false }

    // A `label` (sink mode) replaces the bar.
    function flash(title, icon, level, muted, label): void {
        if (!root.ready) return;
        root.title = title; root.icon = icon; root.level = level; root.muted = muted;
        root.showBar = label === undefined; root.label = label || "";
        root.shown = true;
        linger.restart();
    }

    // ---- audio ------------------------------------------------------------
    // The devices and their numbers come from the Volume singleton, which is
    // also what keeps them bound; this file only decides when to flash. Watching
    // the singleton's plain properties rather than each node's audio object also
    // means there is no target to re-bind when the default device changes.
    function volumeFlash(): void {
        if (root.sinkGuard || !Volume.sink) return;
        root.flash("Volume", Volume.muted ? "󰖁" : "󰕾", Volume.volume, Volume.muted);
    }
    function micFlash(): void {
        if (!Volume.source) return;
        root.flash("Microphone", Volume.micMuted ? "󰍭" : "󰍬", Volume.micVolume, Volume.micMuted);
    }

    Connections {
        target: Volume
        // A new default sink names itself instead of showing a level (see sinkGuard).
        function onSinkChanged(): void {
            if (!Volume.sink) return;
            root.sinkGuard = true;
            guard.restart();
            root.flash("Output", "󰓃", 0, false, Volume.sinkName);
        }
        function onVolumeChanged(): void { root.volumeFlash(); }
        function onMutedChanged(): void { root.volumeFlash(); }
        function onMicVolumeChanged(): void { root.micFlash(); }
        function onMicMutedChanged(): void { root.micFlash(); }
    }

    // ---- brightness -------------------------------------------------------
    // The `ready` gate above already swallows the value that arrives with the
    // connection, which is only telling us where brightness already was.
    Connections {
        target: Reach
        function onBrightnessChanged(): void { root.flash("Brightness", "󰃟", Reach.brightness, false); }
    }

    // ---- power mode -------------------------------------------------------
    // Flashed by PowerProfile.apply() — the name (no bar), like the sink mode.
    Connections {
        target: PowerProfile
        function onFlashed(mode): void { var m = PowerProfile.info(mode); root.flash("Power mode", m.icon, 0, false, m.label); }
    }

    // ---- surface ----------------------------------------------------------
    // Drawn as a notification card in the top-right column (Corner.qml): same
    // width, border and header as NotificationPopups' cards, under the
    // agent-desk panel when that's open, and the popups move down while it's
    // shown. Behaviour is unchanged: it updates in place, lingers 1.6 s, and
    // never enters the notification history.
    // The card's height is its content's, so it stays a compact strip rather
    // than a notification-sized box. Read off the first output's window (every
    // output draws the same card at the same global scale).
    property real cardHeight: 0
    Binding {
        target: Corner
        property: "osdHeight"
        value: root.shown ? root.cardHeight : 0
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: win.modelData
            visible: root.shown

            color: "transparent"
            exclusiveZone: 0
            WlrLayershell.layer: WlrLayer.Overlay
            anchors { top: true; right: true }
            margins { top: Corner.osdTop(win.modelData.name); right: Corner.gap }
            implicitWidth: Corner.cardWidth
            implicitHeight: content.implicitHeight + root.s(24)

            Binding {
                when: win.modelData === Quickshell.screens[0]
                target: root
                property: "cardHeight"
                value: win.implicitHeight
            }

            CornerCard {
                anchors.fill: parent
                borderColor: root.muted ? Theme.red : Theme.mauve

                Column {
                    id: content
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: root.s(12) }
                    spacing: root.s(6)

                    Txt {
                        height: root.s(20)
                        text: root.title
                        color: Theme.subtext0
                        font.pixelSize: root.s(15)
                    }

                    Row {
                        width: parent.width
                        height: root.s(34)
                        spacing: root.s(14)

                        Txt {
                            id: iconCell
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.s(28)
                            text: root.icon
                            color: root.muted ? Theme.red : Theme.text
                            font.pixelSize: root.s(24)
                        }

                        // Level modes: track + fill + percentage.
                        Gauge {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: root.showBar
                            width: parent.width - iconCell.width - pct.width - parent.spacing * 2
                            fraction: Math.max(0, Math.min(100, root.level)) / 100
                            fillColor: root.muted ? Theme.red : Theme.mauve
                        }

                        Txt {
                            id: pct
                            anchors.verticalCenter: parent.verticalCenter
                            visible: root.showBar
                            width: root.s(56)
                            horizontalAlignment: Text.AlignRight
                            text: root.level + "%"
                            color: root.muted ? Theme.red : Theme.subtext0
                            font.pixelSize: root.s(18)
                        }

                        // Sink / power mode: just the name.
                        Txt {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !root.showBar
                            width: parent.width - iconCell.width - parent.spacing
                            elide: Text.ElideRight
                            text: root.label
                            font.pixelSize: root.s(20)
                            font.bold: true
                        }
                    }
                }
            }
        }
    }
}
