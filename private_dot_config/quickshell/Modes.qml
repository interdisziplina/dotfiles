pragma Singleton
// What the control centre switches: staying awake, night light and the timer.
// Nothing polls: the texts follow the minute clock.
//   qs ipc call centre toggle | awake | night | timer 25   (timer 0 cancels)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Singleton {
    id: root

    // ---- the panel, so that bar and notifications can make room for it ----
    property bool open: false
    property var screen: null           // where it is (or was last) open
    property real bottom: 0             // its lower edge, seen from below the bar
    // s: the screen to open on
    function toggle(s) {
        if (open) { open = false; return }
        screen = s
        open = true
    }

    PersistentProperties {              // survives a hot reload, not a restart
        id: keep
        reloadableId: "metro-modes"
        property real awakeUntil: 0     // ms; 0 off, -1 until switched off
        property bool night: false
        property bool dark: false       // was it night by the timetable when last looked
        property real timerEnd: 0       // ms; 0 = none
        property real timerTotal: 0
        property string stowed: "[]"    // JSON, as lists do not survive
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    // Remaining ms, looked at again every minute
    function until(end) { clock.date; return Math.max(0, end - Date.now()) }
    function span(ms) {
        const m = Math.ceil(ms / 60000)
        return m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "")
    }

    // ---- screens whose bar is put away, by the corner at the top left ----
    readonly property var stowed: JSON.parse(keep.stowed)
    function stow(name) { keep.stowed = JSON.stringify(stowed.includes(name) ? stowed.filter(n => n !== name) : [...stowed, name]) }

    // ---- stay awake: no dimming, locking, screen off or suspend when idle ----
    // hypridle respects systemd's idle lock. cat ends when the bar does, however
    // it ends, so the lock can never outlive the bar.
    readonly property bool awake: keep.awakeUntil !== 0
    readonly property bool awakeForever: keep.awakeUntil < 0
    readonly property string awakeLeft: awakeForever ? "until switched off" : span(until(keep.awakeUntil)) + " left"
    // 0 ends it, -1 is without limit
    function stayAwake(minutes) { keep.awakeUntil = minutes < 0 ? -1 : minutes > 0 ? Date.now() + 60000 * minutes : 0 }
    Process {
        running: root.awake
        stdinEnabled: true
        command: ["systemd-inhibit", "--what=idle", "--mode=block", "--who=Metro bar", "--why=Stay awake", "cat"]
        // Not allowed or killed: do not claim to be awake.
        onExited: if (root.awake) root.stayAwake(0)
    }
    IdleMonitor { id: away; enabled: root.awake; timeout: 360; respectInhibitors: false }
    Timer {
        // Restarted by the minute clock, so time spent suspended counts too
        running: keep.awakeUntil > 0
        interval: Math.max(1, root.until(keep.awakeUntil))
        onTriggered: {
            // hypridle does not catch up on idling it was told to ignore
            const gone = away.isIdle
            root.stayAwake(0)
            if (gone) Quickshell.execDetached(["loginctl", "lock-session"])
        }
    }

    // ---- night light ----
    // With a timetable it switches at both times. Switching it by hand in between
    // is respected until the next of them, as on a phone.
    readonly property bool night: keep.night
    readonly property int warmth: saved.warmth
    readonly property bool nightAuto: saved.auto
    readonly property int nightFrom: saved.from         // minutes after midnight
    readonly property int nightTo: saved.to
    readonly property bool dark: {
        if (!saved.auto) return false
        const m = 60 * clock.hours + clock.minutes
        return saved.from <= saved.to ? m >= saved.from && m < saved.to : m >= saved.from || m < saved.to
    }
    function followClock() {
        if (!saved.auto || dark === keep.dark) return      // without a timetable nothing changes by itself
        keep.dark = dark
        keep.night = dark
    }
    // Not before the state from before a reload is back, or it would be overruled
    onDarkChanged: followClock()
    PersistentProperties { reloadableId: "metro-modes-ready"; onLoaded: root.followClock() }
    function setNight(on) { keep.night = on }
    // Switched off, everything stays as it is; switched on, the timetable counts at once
    function setAuto(on) {
        saved.auto = on
        if (on) { keep.dark = dark; keep.night = dark }
        save.restart()
    }
    function hhmm(m) { return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0") }
    // which: "from" or "to"
    function shift(which, later) {      // half an hour at a time
        saved[which] = (saved[which] + (later ? 30 : 1410)) % 1440
        save.restart()
    }
    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/metro-modes.json"
        blockLoading: true
        printErrors: false
        JsonAdapter {
            id: saved
            property bool auto: true
            property int from: 18 * 60
            property int to: 4 * 60
            property int warmth: 4500
        }
    }
    Timer { id: save; interval: 500; onTriggered: file.writeAdapter() }
    function stepWarmth(up) {           // up = warmer
        saved.warmth = Math.max(2500, Math.min(6000, saved.warmth + (up ? -250 : 250)))
        save.restart()
        if (night) warm.restart()
    }
    Process {                           // setpriv: ends together with the bar
        id: sunset
        running: root.night
        command: ["setpriv", "--pdeathsig", "TERM", "hyprsunset", "-t", String(saved.warmth)]
        onExited: if (root.night) keep.night = false
    }
    // While scrolling: tell the running hyprsunset only the last value
    Timer {
        id: warm
        interval: 80
        onTriggered: Quickshell.execDetached(["hyprctl", "-q", "hyprsunset", "temperature", String(saved.warmth)])
    }

    // ---- timer ----
    readonly property bool timing: keep.timerEnd > 0
    readonly property real timerLeft: until(keep.timerEnd)
    readonly property int timerMinutes: timing ? Math.ceil(timerLeft / 60000) : 0
    readonly property real timerShare: timing ? Math.min(1, timerLeft / keep.timerTotal) : 0
    property var rung: null             // the message that the last timer has ended
    // A new timer (0: none) also puts away the message of the last one
    function setTimer(minutes) {
        if (rung && Notes.popups.includes(rung)) Notes.dismiss(rung)
        rung = null
        keep.timerTotal = 60000 * minutes
        keep.timerEnd = minutes > 0 ? Date.now() + keep.timerTotal : 0
    }
    Timer {
        running: root.timing
        interval: Math.max(1, root.timerLeft)
        onTriggered: {
            const total = keep.timerTotal
            root.setTimer(0)
            root.rung = Notes.post({ app: "Timer", glyph: Theme.glyph(0xF051B), summary: Lines.pick("timer"), body: "Your " + root.span(total) + " timer has ended." })
            if (!Notes.dnd) Quickshell.execDetached(["pw-play", "--volume=0.5", "/usr/share/sounds/freedesktop/stereo/complete.oga"])
        }
    }

    // One line for the bar, shown only when pointing at the terminus
    readonly property string summary: Recorder.active ? "Recording · " + Recorder.length : timing ? timerMinutes + " min left" : awake ? (awakeForever ? "Staying awake" : "Awake " + span(until(keep.awakeUntil))) : ""

    IpcHandler {
        target: "centre"
        function toggle(): void { root.toggle(Quickshell.screens.find(s => s.name === Sys.focusedScreen()) ?? Quickshell.screens[0]) }
        function awake(): string { root.stayAwake(root.awake ? 0 : 120); return root.awake ? root.awakeLeft : "off" }
        function night(): string { root.setNight(!root.night); return root.night ? root.warmth + " K" : "off" }
        function timer(minutes: int): string { root.setTimer(Math.max(0, minutes)); return root.timing ? root.timerMinutes + " min" : "off" }
    }
}
