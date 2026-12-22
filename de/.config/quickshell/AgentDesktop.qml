pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    IpcHandler {
        target: "agentdesk"
        function toggle(): void { AgentDesktopState.togglePanel(""); }
        function hide(): void { AgentDesktopState.panelOpen = false; }
        function open(): void { AgentDesktopState.openPanel(""); }
    }

    // The panel heads the top-right column (Corner.qml); the OSD and the
    // notification popups start below it while it's open.
    Binding {
        target: Corner
        property: "panelHeight"
        value: panel.visible ? panel.implicitHeight : 0
    }
    Binding {
        target: Corner
        property: "panelOutput"
        value: panel.screen ? panel.screen.name : ""
    }

    PanelWindow {
        id: panel
        visible: AgentDesktopState.panelOpen
        screen: Config.screen(AgentDesktopState.panelScreen) || Config.pinScreen
        anchors { top: true; right: true }
        // Styled and placed as a notification card so the corner reads as one
        // column (Corner.qml).
        margins { top: Corner.gap; right: Corner.gap }
        implicitWidth: Corner.cardWidth
        implicitHeight: contents.implicitHeight + Config.s(24)
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        color: "transparent"

        CornerCard { anchors.fill: parent }

        Column {
            id: contents
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Config.s(12) }
            spacing: Config.s(8)

            // Same type scale and layout as a notification card
            // (NotificationPopups.qml): app line, bold status, full-width buttons.
            Column {
                width: parent.width
                spacing: Config.s(2)
                Item {
                    width: parent.width
                    height: appLabel.height
                    Txt { id: appLabel; text: "Agent desktop"; color: Theme.subtext0; font.pixelSize: Config.s(15) }
                    Txt {
                        anchors.right: parent.right
                        text: "×"
                        color: Theme.subtext0
                        font.pixelSize: Config.s(15)
                        MouseArea { anchors.fill: parent; onClicked: AgentDesktopState.panelOpen = false }
                    }
                }
                Txt {
                    width: parent.width
                    font.pixelSize: Config.s(20)
                    font.bold: true
                    wrapMode: Text.WordWrap
                    color: AgentDesktopState.status.running ? Theme.green : Theme.text
                    text: !AgentDesktopState.status.running ? "Stopped"
                        : AgentDesktopState.status.manual ? "You have control · agent paused"
                        : AgentDesktopState.status.paused ? "Agent paused" : "Agent active"
                }
                Repeater {
                    model: AgentDesktopState.status.windows || []
                    delegate: Txt {
                        id: windowEntry
                        required property var modelData
                        width: contents.width
                        color: Theme.subtext0
                        font.pixelSize: Config.s(15)
                        text: (windowEntry.modelData.focused ? "● " : "○ ")
                            + (windowEntry.modelData.title || windowEntry.modelData.appId)
                        elide: Text.ElideRight
                    }
                }
            }
            Row {
                id: buttonRow
                width: parent.width
                spacing: Config.s(6)
                Repeater {
                    id: buttons
                    model: AgentDesktopState.status.running
                        ? [{label: "View", args: ["view"]},
                           {label: "Control", args: ["view", "--control"]},
                           {label: AgentDesktopState.status.paused ? "Resume" : "Pause",
                            args: [AgentDesktopState.status.paused ? "resume" : "pause"]},
                           {label: "Stop", args: ["stop"]}]
                        : [{label: "Start", args: ["start"]}]
                    delegate: Rectangle {
                        id: button
                        required property var modelData
                        width: (buttonRow.width - (buttons.count - 1) * buttonRow.spacing) / buttons.count
                        height: Config.s(28)
                        color: buttonMouse.containsMouse ? Theme.surface1 : Theme.surface0
                        radius: Theme.borderRadius
                        Txt {
                            anchors.centerIn: parent
                            width: parent.width - Config.s(12)
                            text: button.modelData.label
                            font.pixelSize: Config.s(15)
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: buttonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: AgentDesktopState.run(button.modelData.args)
                        }
                    }
                }
            }
            Txt {
                width: parent.width
                visible: text.length > 0
                text: AgentDesktopState.error || AgentDesktopState.status.error || ""
                color: Theme.red
                font.pixelSize: Config.s(11)
                wrapMode: Text.Wrap
            }
        }
    }
}
