pragma ComponentBehavior: Bound
import QtQuick
import ".."   // Theme, Config, Txt, Poll and the root singletons

// Blocks in reach's config.zon order, joined by the same "|" delimiter.
Row {
    id: root

    required property BarStatusData statusData
    required property int fontSize
    required property int trayIconSize
    required property string screenName

    spacing: 0
    // Keep the first status block separated from the title's app_id, even
    // when the tray is hidden.
    leftPadding: Config.s(8)

    component Block: Txt {
        // Trailing "|" in the same colour and font, for as long as this block shows.
        property bool delim: true
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: Theme.overlay1
        font.pixelSize: root.fontSize
        rightPadding: delim ? sep.implicitWidth : 0
        Txt {
            id: sep
            visible: parent.delim
            anchors.right: parent.right
            text: "|"
            color: Theme.overlay1
            font.pixelSize: root.fontSize
        }
    }

    component Delim: Block {
        text: "|"
        delim: false
    }

    BarTray {
        id: tray
        anchors.verticalCenter: parent.verticalCenter
        iconSize: root.trayIconSize
    }
    // The tray's padding and this extra gap keep icons clear of the delimiter.
    Delim {
        visible: tray.visible
        rightPadding: Config.s(8)
    }

    // Activity blocks: shown only while something is running, like REC.
    // Config.on() comes first in each binding so a feature that's off never
    // builds its singleton (AgentDesktopState polls its status file).
    // The agent desktop: badge, then its open windows (status.json's `windows`,
    // the same shape as reach's socket, so the taskbar's AppGlyph draws them).
    // Badge or a window's name opens the pane; × (or a middle click) closes the
    // window as the user, which the supervisor allows even while the agent holds
    // the desktop, and which is how a terminal with no close button of its own
    // goes away.
    Row {
        id: agent
        readonly property bool on: Config.on("agentDesktop") && AgentDesktopState.status.running
        readonly property bool paused: on && AgentDesktopState.status.paused
        readonly property var wins: on ? (AgentDesktopState.status.windows || []).slice().sort((a, b) => a.id - b.id) : []
        visible: on
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height

        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: agent.paused ? "󰚩 AI paused" : "󰚩 AI"
            color: agent.paused ? Theme.peach : Theme.green
            font.pixelSize: root.fontSize
            rightPadding: Config.s(4)
            MouseArea {
                anchors.fill: parent
                onClicked: AgentDesktopState.openPane()
            }
        }

        Repeater {
            // zq: a plain array model rebuilds every chip on each status write
            // (at most once a second, only when something changed). Fine for a
            // handful of windows; a ListModel keyed by id if it ever flickers.
            model: agent.wins

            Rectangle {
                id: chip
                required property var modelData
                readonly property color fg: chip.modelData.focused ? Theme.text : Theme.overlay1

                width: chipRow.implicitWidth
                height: agent.height
                color: hover.containsMouse ? Theme.surface0 : "transparent"
                // Dimmed from the click until the window is gone (or 5 s pass).
                opacity: AgentDesktopState.closing[chip.modelData.id] !== undefined ? 0.35 : 1

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton)
                            AgentDesktopState.closeWindow(chip.modelData.id);
                        else
                            AgentDesktopState.openPane();
                    }
                }

                Row {
                    id: chipRow
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: Config.s(4)
                    spacing: Config.s(4)

                    AppGlyph {
                        anchors.verticalCenter: parent.verticalCenter
                        win: chip.modelData
                        fg: chip.fg
                        size: root.trayIconSize
                    }
                    Txt {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Config.s(120))
                        text: chip.modelData.title || chip.modelData.appId || ("window " + chip.modelData.id)
                        color: chip.fg
                        font.pixelSize: root.fontSize
                        elide: Text.ElideRight
                    }
                    Txt {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "×"
                        color: closeArea.containsMouse ? Theme.red : Theme.overlay0
                        font.pixelSize: root.fontSize
                        rightPadding: Config.s(4)
                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: AgentDesktopState.closeWindow(chip.modelData.id)
                        }
                    }
                }
            }
        }
    }
    Delim {
        visible: agent.on
        leftPadding: Config.s(4)
    }
    Block {
        visible: Recorder.recording
        text: "󰑊 REC"
        color: Theme.red
    }
    Block {
        readonly property string phase: Config.on("dictate") ? Dictate.phase : "idle"
        visible: phase !== "idle"
        text: phase === "recording" ? (Dictate.live ? "󰍬 LIVE" : "󰍬 DICT") : "󰍬 …"
        color: phase === "recording" ? Theme.red : Theme.peach
    }
    Block {
        text: root.statusData.ip
    }
    Block {
        text: root.statusData.sinkName
        visible: text.length > 0
    }
    Block {
        text: "󰂱 " + root.statusData.bluetooth
        visible: root.statusData.bluetooth !== ""
    }
    Block {
        text: Volume.volume + "%"
    }
    // An unmuted mic warns that the room is being heard; muted is quiet.
    Block {
        text: Volume.micVolume + "%"
        color: Volume.micMuted ? Theme.overlay1 : Theme.red
    }
    Block {
        text: root.statusData.clock
        color: Theme.subtext1
        delim: Power.present
    }
    Block {
        visible: Power.present
        delim: false
        text: root.statusData.batteryGlyph + " " + Power.level + "%"
        // Bright grey like the clock, green while on mains (onAc, not
        // charging: a threshold hold on AC is still plugged in). Low
        // (Power.low, gated on onAc — a threshold hold on AC is not a dying
        // battery) turns it into a red block with white text.
        color: Power.low ? Theme.alertFg : Power.onAc ? Theme.green : Theme.subtext1
        leftPadding: Power.low ? Config.s(6) : 0
        rightPadding: leftPadding
        Rectangle {
            z: -1
            anchors.fill: parent
            visible: Power.low
            color: Theme.red
            radius: Theme.borderRadius
        }
    }
}
