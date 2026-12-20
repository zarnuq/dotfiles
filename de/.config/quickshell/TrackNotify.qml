pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

// "Now playing" notification on every MPD track change. MPD only, not the
// active MPRIS player: a Zen tab changing video is not a music change.
//
// - MPRIS metadata arrives field by field (title, then artist, then art), so a
//   change is settled for 400 ms before it is read.
// - Each popup replaces the previous one (`-r <id>` from the last `-p`), so
//   skipping through ten songs leaves one card, not a stack.
// - The track already playing when the shell starts is not announced.
Scope {
    id: root

    readonly property var player: MpdPlayer.player
    readonly property string key: player
        ? [player.trackTitle, player.trackArtist, player.trackAlbum].join("\u001f") : ""

    property string _last: ""
    property bool _primed: false
    property string _id: ""

    onKeyChanged: settle.restart()

    Timer {
        id: settle
        interval: 400
        onTriggered: {
            var p = root.player;
            if (!p || !p.trackTitle) return;
            if (root.key === root._last) return;
            root._last = root.key;
            if (!root._primed) { root._primed = true; return; }
            root.notify(p);
        }
    }
    // Prime on the first settled read even if nothing ever changes.
    Component.onCompleted: settle.restart()

    function notify(p): void {
        var body = [p.trackArtist, p.trackAlbum].filter(s => s).join(" — ");
        var args = ["notify-send", "-p", "-a", "music", "-u", "low", "-t", "4000"];
        if (root._id !== "") args.push("-r", root._id);
        var art = (p.trackArtUrl || "").replace(/^file:\/\//, "");
        if (art !== "") args.push("-h", "string:image-path:" + art);
        args.push(p.trackTitle, body);
        send.command = args;
        send.running = true;
    }

    Process {
        id: send
        stdout: StdioCollector {
            onStreamFinished: { var t = this.text.trim(); if (/^\d+$/.test(t)) root._id = t; }
        }
    }
}
