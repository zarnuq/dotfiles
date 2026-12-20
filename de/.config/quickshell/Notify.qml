pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick

// Fire-and-forget notifications from the shell to its own server, through
// notify-send. Kept apart from NotificationService: referencing that singleton
// starts the notification server.
//
// Always names the app, so the popup header and the history row say who sent
// it instead of "Unknown". `--` ends the options, so a summary that starts with
// "-" (a dictated transcript) is text, not a flag. Callers that need the reply
// (`-p` for an id, `-A` for an action) run notify-send themselves.
Singleton {
    id: root

    // urgency: "low" | "critical" | "" (normal)
    function send(app, summary, body, urgency): void {
        var a = ["notify-send", "-a", app];
        if (urgency) a.push("-u", urgency);
        a.push("--", summary);
        if (body) a.push(body);
        Quickshell.execDetached(a);
    }
}
