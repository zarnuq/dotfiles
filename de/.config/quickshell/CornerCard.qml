pragma ComponentBehavior: Bound
import QtQuick

// The card chrome shared by the top-right column (Corner.qml): the agent-desk
// panel, the OSD and each notification popup. Only the border colour varies
// (urgency, mute); each caller sizes the card to its own content, so the OSD
// stays a compact strip while a notification grows with its body.
Rectangle {
    id: root
    property color borderColor: Theme.mauve

    color: Theme.base
    border.width: Config.s(2)
    border.color: root.borderColor
    radius: Theme.borderRadius
}
