pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import "Util.js" as Util

// Voice dictation on the local whisper.cpp server (runit user service
// `whisper`), through Dictation.qml's `dictate` IPC target. A singleton because
// the bar shows its state, like Recorder.
//
// The key that STARTS a take picks the mode; either key stops it.
//   Super+y        batch: record, then transcribe the whole take at once and
//                  copy it. Best accuracy: whisper sees every sentence whole.
//   Super+Shift+y  live: scripts/dictate-live.py types each phrase at the
//                  cursor as you pause, and the whole take is copied at the end.
// Every transcript is also a notification, so the menu's history keeps the
// last few after the clipboard has moved on.
Singleton {
    id: root

    // "idle" | "recording" | "transcribing" (batch only: live transcribes as it goes)
    property string phase: "idle"
    property bool live: false
    property bool cancelled: false
    // Live: phrases so far, and whether this take already reported a failure.
    property var said: []
    property bool liveFailed: false

    readonly property string wav: Config.runtimeDir + "/dictate.wav"
    readonly property string server: "http://127.0.0.1:8178/inference"
    // A forgotten take shouldn't keep the room on a mic all afternoon.
    readonly property int maxSeconds: 300

    function start(live): void {
        if (root.phase !== "idle") return;
        root.cancelled = false;
        root.live = !!live;
        if (root.live) {
            root.said = [];
            root.liveFailed = false;
            liveProc.running = true;
        } else {
            rec.running = true;
        }
        root.phase = "recording";
        // Record anyway (it may get unmuted mid-take), but a muted mic is the
        // likeliest reason for an empty transcript, so say it up front.
        if (Volume.micMuted)
            root.notify(true, "Mic is muted", "Alt+End unmutes it");
    }

    // SIGINT either way: parecord writes the WAV sizes and exits 0; the live
    // script transcribes the phrase in progress, then exits 0.
    function stop(): void {
        if (root.phase === "recording") (root.live ? liveProc : rec).signal(2);
    }

    function toggle(live): void {
        if (root.phase === "idle") root.start(live);
        else root.stop();
    }

    // Live has already typed what it heard, so cancel only stops it early and
    // skips the clipboard copy.
    function cancel(): void {
        if (root.phase !== "recording") return;
        root.cancelled = true;
        root.stop();
    }

    function notify(urgent, summary, body): void {
        Notify.send("Dictation", summary, body, urgent ? "critical" : "");
    }

    // whisper marks silence and noise as bracketed tags ([BLANK_AUDIO],
    // [Music]) and breaks lines per segment; dictation wants one line of words.
    function clean(text): string {
        return text.replace(/\[[^\]]*\]/g, " ").replace(/\s+/g, " ").trim();
    }

    // The transcript is the summary, so the notification menu's row (app ·
    // summary) shows the words and Enter there copies them.
    function deliver(text): void {
        if (!text) { root.notify(false, "Heard nothing", ""); return; }
        // Through stdin, never argv: a transcript starting with "-" is a flag.
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy", "_", text]);
        root.notify(false, text, "");
    }

    Process {
        id: rec
        // parecord, not ffmpeg: Gentoo's ffmpeg here is -pulseaudio, and ALSA
        // would bypass PipeWire's default source. --latency-msec matters: the
        // default fragment is 2 s and SIGINT drops whatever is unflushed, which
        // cut the last words off every take (3 s recorded, 2 s in the file).
        command: ["parecord", "--latency-msec=50", "--channels=1", "--rate=16000",
                  "--format=s16le", "--file-format=wav", root.wav]
        stderr: StdioCollector { id: recErr }
        onExited: code => {
            if (root.cancelled) {
                root.phase = "idle";
            } else if (code !== 0) {
                root.phase = "idle";
                root.notify(true, "Recording failed", Util.lastLine(recErr.text, "parecord exit " + code));
            } else {
                root.phase = "transcribing";
                stt.running = true;
            }
        }
    }

    Process {
        id: liveProc
        command: ["python3", Quickshell.shellDir + "/scripts/dictate-live.py", "--type",
                  "--server", root.server]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("T ")) {
                    root.said = root.said.concat([line.slice(2)]);
                } else if (line.startsWith("E ") && !root.liveFailed) {
                    // Once per take: a dead server fails every phrase alike.
                    root.liveFailed = true;
                    root.notify(true, "Live dictation", line.slice(2));
                }
            }
        }
        stderr: StdioCollector { id: liveErr }
        onExited: code => {
            root.phase = "idle";
            if (code !== 0)
                root.notify(true, "Live dictation failed", Util.lastLine(liveErr.text, "exit " + code));
            else if (!root.cancelled)
                root.deliver(root.said.join(" "));
        }
    }

    Timer {
        running: root.phase === "recording"
        interval: root.maxSeconds * 1000
        onTriggered: root.stop()
    }

    Process {
        id: stt
        command: ["curl", "-sS", "--fail", "--max-time", "120", root.server,
                  "-F", "file=@" + root.wav, "-F", "response_format=text", "-F", "temperature=0"]
        stdout: StdioCollector { id: sttOut }
        stderr: StdioCollector { id: sttErr }
        onExited: code => {
            root.phase = "idle";
            if (code === 7)
                root.notify(true, "Whisper server isn't running", "SVDIR=~/.local/sv sv status whisper");
            else if (code !== 0)
                root.notify(true, "Transcription failed", sttErr.text.trim() || ("curl exit " + code));
            else
                root.deliver(root.clean(sttOut.text));
        }
    }
}
