pragma Singleton
// The travel log: how long each workspace was the current one, by day, and how
// many trips there were between them. Time away, locked or suspended does not
// count. No titles, no apps. Kept in the state folder, outside the dotfiles; the
// calendar shows it (TravelMap.qml).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

Singleton {
    id: root
    readonly property int current: Hyprland.focusedWorkspace?.id ?? 0
    readonly property int nap: 180      // seconds without a key or the mouse: away
    property var days: ({})             // "2026-12-29" -> { t: { workspace: seconds }, n: trips }
    property int here: 0                // where we have been
    property real since: 0              // booked up to here
    property bool away: false           // no input for a while
    property bool locked: false         // looked up every minute
    property var recent: []             // the last few bookings, to take back
    property bool dirty: false

    // The names of the days in the file
    function key(date) { return Qt.formatDate(date, "yyyy-MM-dd") }
    // Book the time since the last call. The minute clock calls too, so a longer gap
    // was spent suspended (or is a jump of the clock) and does not count.
    function book() {
        const now = Date.now(), s = (now - since) / 1000
        since = now
        if (away || locked || here <= 0 || s <= 0 || s > 75) return
        add(here, s, 0)
        recent = recent.filter(b => b.to > now - 1000 * (nap + 75)).concat([{ to: now, s: s, ws: here, day: key(new Date()) }])
    }
    // Take back what was booked after that moment
    function unbook(after) {
        for (const b of recent) {
            const s = Math.min(b.s, (b.to - after) / 1000)
            if (s > 0) add(b.ws, -s, 0, b.day)
        }
        recent = []
    }
    // Every minute, once it is known whether the screen is locked
    function tick(isLocked) {
        if (isLocked && !locked) { locked = true; since = Date.now() }     // less than a minute lost
        else { book(); locked = isLocked }
    }
    function add(ws, seconds, trips, day) {
        const k = day ?? key(new Date()), old = days[k] ?? { t: {}, n: 0 }
        const t = Object.assign({}, old.t, { [ws]: Math.max(0, Math.round(10 * ((old.t[ws] ?? 0) + seconds)) / 10) })
        days = Object.assign({}, days, { [k]: { t: t, n: old.n + trips } })
        keep.days = JSON.stringify(days)
        dirty = true
    }
    onCurrentChanged: {
        if (current <= 0) return        // between two, or a special one on top
        book()
        if (here > 0 && here !== current) add(current, 0, 1)
        here = current
    }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: {
            if (!root.away) lock.running = true
            if (root.dirty && clock.minutes % 5 === 0) root.save()
        }
    }
    Process {
        id: lock
        command: ["hyprctl", "locked"]
        stdout: StdioCollector { onStreamFinished: root.tick(text.trim() === "true") }
    }
    IdleMonitor {
        timeout: root.nap
        respectInhibitors: true         // a film is not idling
        onIsIdleChanged: {
            root.book()
            root.away = isIdle
            if (!isIdle) return
            root.unbook(Date.now() - 1000 * root.nap)
            root.save()
        }
    }

    // ---- the file ----
    FileView {
        id: file
        path: Apps.stateDir + "/metro-travel.json"
        blockLoading: true
        blockWrites: true
        atomicWrites: true              // the old file stays until the new one is complete
        printErrors: false
    }
    // Between two saves: carries the log over a reload, where the file may be minutes old
    PersistentProperties {
        id: keep
        reloadableId: "metro-travel"
        property string days: ""
        onReloaded: {
            const d = root.parse(days)
            if (d.whole && days) { root.days = d.days; root.dirty = true }
        }
    }
    // Text -> the days that make sense, and whether that was all of it
    function parse(text) {
        const out = {}
        let whole = true, all = {}
        try { all = JSON.parse(text || "{}") } catch (e) { whole = false }
        if (all === null || typeof all !== "object" || Array.isArray(all)) { all = {}; whole = false }
        for (const k in all) {
            const d = all[k]
            if (/^\d{4}-\d\d-\d\d$/.test(k) && Number.isFinite(d?.n) && d.t && typeof d.t === "object" && Object.values(d.t).every(Number.isFinite)) out[k] = d
            else whole = false
        }
        return { days: out, whole: whole }
    }
    Component.onCompleted: {
        const d = parse(file.text())
        days = d.days
        // Damaged: put it aside before the next save writes over it
        if (!d.whole) Quickshell.execDetached(["cp", "--backup=numbered", file.path, file.path + ".damaged"])
        here = Math.max(0, current)
        since = Date.now()
    }
    Component.onDestruction: if (dirty) save()
    function save() { dirty = false; file.setText(JSON.stringify(days)) }

    // ---- looking back ----
    function sum(from, count) {         // that many days from a date on
        const t = {}
        let n = 0, most = 0
        for (let i = 0; i < count; i++) {
            const d = days[key(new Date(from.getFullYear(), from.getMonth(), from.getDate() + i))]
            if (!d) continue
            n += d.n
            for (const ws in d.t) { t[ws] = (t[ws] ?? 0) + d.t[ws]; most = Math.max(most, t[ws]) }
        }
        return { t: t, n: n, most: most }
    }
    function span(s) {
        const m = Math.round(s / 60)
        return m < 1 ? "under a minute" : m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "")
    }
}
