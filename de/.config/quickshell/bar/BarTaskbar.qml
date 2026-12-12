pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import ".."   // Theme, Config, Txt and the root singletons

// The bar's left and centre: this output's windows grouped by desktop.
//
//   ┃1┃ ▣ Home — Dolphin ║ ▢ kali : zsh — Konsole ┃ │ ┃3┃ ▢▢ │ ┃4┃ ▢
//
// Each group opens with its desktop number, drawn exactly like Bar.qml's old
// desktop cells (which this replaces) and shown by the same rule: a desktop
// appears if it is the current one or has windows, so vacant ones stay hidden.
// The current desktop's group gets full buttons (icon + elided title, the
// focused one in mauve) sharing whatever width the other groups leave; every
// other group is collapsed to icons. A thin divider separates groups.
//
// Fed by the `windows` array on reach's state socket (Reach.groupsOn). Bar.qml
// shows this only once that field has arrived; an older reach keeps the old
// desktop row and title/app_id display.
//
// No click action: the state socket is read-only. Click-to-focus (a button) or
// click-to-view (a label or collapsed icon) would need reach's agent socket
// (`focus ID`, with the same id as here) or a new command.
Item {
    id: root

    required property string outputName
    required property int fontSize
    required property int iconSize

    function s(n) { return Config.s(n); }

    readonly property var wm: Reach.forScreen(root.outputName)
    readonly property int current: root.wm ? root.wm.desktop : 0
    readonly property var groups: Reach.groupsOn(root.outputName)
    readonly property bool isSelected: Reach.selected(root.outputName)

    readonly property int spacing: root.s(2)
    readonly property int maxButtonWidth: root.s(240)
    readonly property int iconGap: root.s(3)
    readonly property int groupPad: root.s(4)
    readonly property int dividerWidth: root.s(1) + 2 * root.s(4)

    // Width maths are done from the data, never from item widths: the current
    // group's share is "what the others leave", and reading it back off the
    // laid-out Row would be a binding loop.
    TextMetrics {
        id: digit
        font.family: Theme.font
        font.pixelSize: root.fontSize
        text: "0"
    }
    // Same as Bar.qml's cell (label + 13); measured, so the budget is exact.
    function labelWidth(d) {
        return Math.ceil(digit.advanceWidth * String(d).length) + root.s(13);
    }
    function collapsedWidth(n) {
        return root.groupPad * 2 + n * root.iconSize + Math.max(0, n - 1) * root.iconGap;
    }
    function groupFor(d) {
        for (var i = 0; i < root.groups.length; i++)
            if (root.groups[i].desktop === d)
                return root.groups[i];
        return null;
    }

    // Desktops drawn, in order: every group, plus the current one if empty.
    readonly property var shown: {
        var ds = root.groups.map(g => g.desktop);
        if (root.current > 0 && ds.indexOf(root.current) === -1)
            ds.push(root.current);
        return ds.sort((a, b) => a - b);
    }
    readonly property var currentWins: {
        var g = root.groupFor(root.current);
        return g ? g.windows : [];
    }
    // Width left for the current group's buttons (with their leading gaps).
    readonly property int leftover: {
        var used = Math.max(0, root.shown.length - 1) * root.dividerWidth;
        for (var i = 0; i < root.shown.length; i++) {
            var d = root.shown[i];
            used += root.labelWidth(d);
            if (d !== root.current)
                used += root.collapsedWidth(root.groupFor(d).windows.length);
        }
        return Math.max(0, root.width - used);
    }
    // Every button the same width, capped, shrinking together to fit.
    readonly property int buttonWidth: Math.max(0, Math.floor(Math.min(root.maxButtonWidth,
        (root.leftover - root.spacing * root.currentWins.length) / Math.max(root.currentWins.length, 1))))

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

    // A window's icon, or — when nothing resolves — the first letter of its
    // app_id (else title) in a small box, so a window never renders blank.
    component AppGlyph: Item {
        id: glyph
        required property var win
        required property color fg
        width: root.iconSize
        height: root.iconSize

        Image {
            id: img
            anchors.fill: parent
            visible: img.source != "" && img.status !== Image.Error
            sourceSize.width: root.iconSize
            sourceSize.height: root.iconSize
            fillMode: Image.PreserveAspectFit
            source: root.iconFor(glyph.win.appId)
        }

        Rectangle {
            visible: !img.visible
            anchors.centerIn: parent
            width: root.iconSize - root.s(2)
            height: width
            color: "transparent"
            border.width: root.s(1)
            border.color: glyph.fg

            Txt {
                anchors.centerIn: parent
                text: (glyph.win.appId || glyph.win.title || "?").charAt(0).toUpperCase()
                color: glyph.fg
                font.pixelSize: Math.round(root.iconSize * 0.6)
            }
        }
    }

    clip: true

    Rectangle {
        anchors.fill: parent
        color: Theme.base
    }

    Row {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }

        Repeater {
            model: Reach.desktops

            Row {
                id: group
                required property int index

                readonly property int desktop: group.index + 1
                readonly property bool active: root.current === group.desktop
                readonly property var wins: {
                    var g = root.groupFor(group.desktop);
                    return g ? g.windows : [];
                }

                // The old row's rule (viewed or occupied), so vacant desktops
                // stay hidden.
                visible: group.active || group.wins.length > 0
                height: parent.height

                // Not before the first group shown.
                Item {
                    visible: root.shown.length > 0 && group.desktop !== root.shown[0]
                    width: root.dividerWidth
                    height: parent.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: root.s(1)
                        height: Math.round(parent.height * 0.6)
                        color: Theme.surface1
                    }
                }

                // The desktop number, styled as Bar.qml's desktop cell.
                Rectangle {
                    id: cell
                    readonly property color fg: group.active ? Theme.base : Theme.overlay1

                    width: root.labelWidth(group.desktop)
                    height: parent.height
                    color: group.active ? Theme.lavender : Theme.base

                    Txt {
                        anchors.centerIn: parent
                        text: group.desktop
                        color: cell.fg
                        font.pixelSize: root.fontSize
                    }
                }

                // Current desktop: full buttons.
                Row {
                    visible: group.active && group.wins.length > 0
                    height: parent.height
                    leftPadding: root.spacing
                    spacing: root.spacing

                    Repeater {
                        // zq: plain JS array models (here and in the collapsed
                        // icons), so every snapshot rebuilds every button and
                        // icon (icons come back from the image cache). Ceiling:
                        // churn on busy desktops. Upgrade: a ListModel synced by
                        // `id` if it shows.
                        model: group.active ? group.wins : []

                        Rectangle {
                            id: btn
                            required property var modelData

                            readonly property bool focused: btn.modelData.focused
                            readonly property color fg: btn.focused ? Theme.barSelectFg : Theme.overlay1

                            width: root.buttonWidth
                            height: parent.height
                            color: btn.focused ? Theme.mauve : Theme.base

                            Row {
                                id: content
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: root.s(6)
                                    rightMargin: root.s(6)
                                }
                                spacing: root.s(5)

                                AppGlyph {
                                    id: icon
                                    anchors.verticalCenter: parent.verticalCenter
                                    win: btn.modelData
                                    fg: btn.fg
                                }

                                Txt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(0, content.width - icon.width - content.spacing)
                                    text: btn.modelData.title || btn.modelData.appId
                                    color: btn.fg
                                    font.pixelSize: root.fontSize
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }

                // Current desktop, empty: one button-sized slot, mauve on the
                // selected output — the old title region's "this monitor" cue,
                // so landing on an empty monitor/desktop is visible at a glance.
                Item {
                    visible: group.active && group.wins.length === 0
                    width: root.spacing + root.buttonWidth
                    height: parent.height

                    Rectangle {
                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                        width: root.buttonWidth
                        color: root.isSelected ? Theme.mauve : Theme.base
                    }
                }

                // Other desktops: icons only.
                Row {
                    visible: !group.active && group.wins.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: root.groupPad
                    rightPadding: root.groupPad
                    spacing: root.iconGap

                    Repeater {
                        model: group.active ? [] : group.wins

                        AppGlyph {
                            id: mini
                            required property var modelData
                            win: mini.modelData
                            fg: Theme.overlay1
                        }
                    }
                }
            }
        }
    }
}
