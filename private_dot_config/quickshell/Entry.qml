// One notification: only the data, NoteCard and NoteList draw it. Text is copied out of the D-Bus object, because that object
// disappears the moment the app withdraws it, while the card is still leaving.
import QtQuick
import Quickshell.Services.Notifications

QtObject {
    id: root
    property var n: null                // null for the bar's own messages
    property string app
    property string summary
    property string body
    property string icon
    property bool picture: false        // icon is a photo or avatar, not an app icon
    property bool critical: false
    property bool through: false        // shown even when quiet
    property string glyph: ""          // instead of an icon, for the bar's own messages
    property var run: null              // what a click does, for the bar's own messages
    property bool keep: true            // goes to the missed list when it times out
    property real total: 6              // seconds on screen, 0 = until dismissed
    property real left: total
    property bool leaving: false
    property bool paused: false
    property real h: 0                  // height of its card
    signal refreshed()

    // Only simple formatting; above all no <img>, which could load remote files. So not
    // the bad tags are taken out but the good ones let through: they are set aside
    // (between \x01 and \x02), and every < that is left becomes ordinary text.
    function clean(t) {
        return t.replace(/[\x01\x02]/g, "")
            .replace(/&(apos|#39);/g, "'").replace(/&(?!(amp|lt|gt|quot|nbsp|#\d+|#x[\da-f]+);)/gi, "&amp;")
            .replace(/<br\s*\/?>/gi, "\n")
            .replace(/<(\/?[biu])\s*>/gi, "\x01$1\x02")
            .replace(/<a\s[^<>]*?href\s*=\s*(["'])(https?:\/\/[^"'<>\s\\]+)\1[^<>]*>/gi, (all, q, url) => "\x01a href=\"" + url.replace(/&amp;/g, "&") + "\"\x02")      // Qt takes addresses as they are
            .replace(/<\/a\s*>/gi, "\x01/a\x02")
            .replace(/<\/?[a-z][^<>]*>/gi, "")      // other complete tags: only their text
            .replace(/</g, "&lt;").replace(/>/g, "&gt;")
            .replace(/\x01/g, "<").replace(/\x02/g, ">")
            .trim().replace(/\n+/g, "<br>")
    }
    // Copy it out; urgent ones and those with no time limit stay until dismissed
    function read() {
        if (!n) return
        app = n.appName === "notify-send" ? "" : n.appName; summary = n.summary; body = clean(n.body)
        critical = n.urgency === NotificationUrgency.Critical
        keep = !n.transient
        picture = /^(file:|image:|\/)/.test(n.image)      // nothing from the network here either
        icon = picture ? n.image : Sys.iconFor([n.appIcon, n.desktopEntry, n.appName])
        const t = n.expireTimeout
        total = critical || t === 0 ? 0 : t > 0 ? Math.max(4, Math.min(20, t / 1000)) : 6
        left = total
    }
    // Buttons on the card. "default" is what a click on the card itself does.
    readonly property var actions: n ? n.actions.filter(a => a.identifier !== "default" && a.text !== "") : []

    property Connections watch: Connections {
        target: root.n
        function onSummaryChanged() { root.read(); root.refreshed() }
        function onBodyChanged() { root.read(); root.refreshed() }
        function onClosed() { root.n = null; Notes.drop(root) }
    }
}
