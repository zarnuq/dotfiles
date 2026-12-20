pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// MPD's MPRIS player (mpd-mpris on the bus), or null. Media keys, the now-playing
// card, the music window's art and the track-change notification all want MPD
// specifically, never whichever player is active: a Zen tab is not the music.
Singleton {
    id: root

    readonly property var player: {
        var ps = Mpris.players ? Mpris.players.values : [];
        for (var i = 0; i < ps.length; i++)
            if ((ps[i].dbusName || "").toLowerCase().indexOf("mpd") >= 0) return ps[i];
        return null;
    }
}
