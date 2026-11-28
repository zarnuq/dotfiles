pragma ComponentBehavior: Bound
import QtQuick
import "RowSync.js" as RowSync

// Shared browse list for the non-queue tabs: virtualized rows, keyboard cursor,
// hover guard. Like the queue, the view's model is a count-only ListModel
// synced by RowSync and rows read their record by index: a plain array model
// threw the view back to the top whenever a pane re-read the list in place
// (deleting a playlist song, a library rescan).
Item {
    id: root

    property var rows: []
    property var _prevRows: []
    property ListModel _rowModel: ListModel {}
    property int cursor: 0
    property Component rowDelegate: null
    property string emptyText: "nothing here"
    property bool busy: false

    readonly property int count: root.rows.length
    readonly property int viewportRows: Math.max(1, Math.floor(list.height / Ui.rowH))
    readonly property var current: root.cursor >= 0 && root.cursor < root.count
                                   ? root.rows[root.cursor] : null
    // What a browse pane's status bar reads: "3 / 120", or "reading…" while
    // the rows are being fetched.
    readonly property string status: root.busy ? "reading…"
                                     : (root.count > 0 ? root.cursor + 1 : 0) + " / " + root.count

    signal activated(int index)

    function moveTo(i): void {
        if (root.count > 0) root.cursor = Math.max(0, Math.min(root.count - 1, i));
    }
    function moveBy(delta): void { root.moveTo(root.cursor + delta); }

    // The URI under the cursor, for the C-a picker.
    function currentUris() {
        return root.current && root.current.file ? [root.current.file] : [];
    }

    // A fresh list starts at its beginning; that is the point of descending.
    function resetCursor(): void {
        root.cursor = 0;
        list.positionViewAtBeginning();
    }

    // After new rows land. `keep` is for re-reading the list already in view:
    // moveTo clamps, so one that shrank underneath cannot leave the cursor
    // past the end. Anything else is a fresh list and starts at the top.
    function settle(keep): void {
        if (keep) root.moveTo(root.cursor);
        else root.resetCursor();
    }

    onCursorChanged: list.positionViewAtIndex(root.cursor, ListView.Contain)

    // rmpc's navigation half. Returns true when consumed, so a pane adds only
    // its own keys on top.
    function navKey(event) {
        var ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        var shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        switch (event.key) {
        case Qt.Key_J: if (!shift) { root.moveBy(1); return true; } break;
        case Qt.Key_K: if (!shift) { root.moveBy(-1); return true; } break;
        case Qt.Key_G: root.moveTo(shift ? root.count - 1 : 0); return true;
        case Qt.Key_D: if (ctrl) { root.moveBy(Math.floor(root.viewportRows / 2)); return true; } break;
        case Qt.Key_U: if (ctrl) { root.moveBy(-Math.floor(root.viewportRows / 2)); return true; } break;
        case Qt.Key_Return:
        case Qt.Key_Enter: if (root.current) root.activated(root.cursor); return true;
        }
        return false;
    }

    // A new list must not inherit the old one's pointer baseline.
    onRowsChanged: {
        Ui.resetHover();
        RowSync.sync(root._rowModel, root._prevRows, root.rows,
                     row => row.file || row.directory || row.playlist || row._type || (row._new ? "new" : ""));
        root._prevRows = root.rows;
    }

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        model: root._rowModel
        currentIndex: root.cursor
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 0
        delegate: root.rowDelegate

        MusicScrollBar { view: list }
    }

    MusicEmpty {
        visible: root.count === 0
        text: root.busy ? "loading…" : root.emptyText
    }
}
