pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// Notification server (replaces mako). Owns org.freedesktop.Notifications,
// keeps a rolling history + a DND flag. Live popups render in
// NotificationPopups; history/DND feed the Notifications menu.
Singleton {
    id: root
    property bool paused: false        // do-not-disturb
    property var history: []           // [{ app, summary, body, time, count }], newest first, max 20

    readonly property var live: server.trackedNotifications

    // Repeats collapse. A notification identical (app, summary, body) to one
    // still on screen replaces it and inherits its count, so a spammy sender
    // shows one card reading "3×" instead of a stack of copies. counts is
    // keyed by notification id; reassigned whole so bindings see the change.
    property var counts: ({})
    function countOf(n) { return (n && root.counts[n.id]) || 1; }
    function keyOf(n) { return (n.appName || "") + "\u001f" + (n.summary || "") + "\u001f" + (n.body || ""); }

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: true

        onNotification: (notif) => {
            var key = root.keyOf(notif);

            // History regardless of DND (mako's invisible=1 still logged). A
            // repeat of the newest row bumps that row instead of adding one.
            var h = root.history.slice();
            if (h.length && h[0].key === key) {
                h[0] = Object.assign({}, h[0], { count: h[0].count + 1, time: Date.now() });
            } else {
                h.unshift({ app: notif.appName || "Unknown", summary: notif.summary || "No summary",
                            body: notif.body || "", time: Date.now(), count: 1, key: key });
                h = h.slice(0, 20);
            }
            root.history = h;

            // DND suppresses the popup; otherwise keep it on-screen.
            if (root.paused) return;
            var c = Object.assign({}, root.counts);
            var n = 1;
            var v = server.trackedNotifications.values.slice();
            for (var i = 0; i < v.length; i++) {
                if (root.keyOf(v[i]) !== key) continue;
                n += root.countOf(v[i]);
                delete c[v[i].id];
                v[i].expire();
            }
            if (n > 1) c[notif.id] = n;
            root.counts = c;
            notif.tracked = true;
            // Drop the count once the card goes, or ids would pile up all session.
            notif.closed.connect(() => {
                if (!(notif.id in root.counts)) return;
                var d = Object.assign({}, root.counts);
                delete d[notif.id];
                root.counts = d;
            });
        }
    }

    function toggleDnd(): void { root.paused = !root.paused; }

    function remove(i): void {
        var h = root.history.slice();
        h.splice(i, 1);
        root.history = h;
    }

    // Clear the on-screen popups AND the history list: dismissing the popups
    // alone (mako parity: `dismiss -a`) left every row in the menu in place and
    // read as a key that does nothing.
    function clear(): void {
        var v = server.trackedNotifications.values;
        for (var i = v.length - 1; i >= 0; i--) v[i].dismiss();
        root.history = [];
        root.counts = {};
    }
}
