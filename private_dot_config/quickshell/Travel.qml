pragma Singleton
// The travel log: how long each workspace was the current one, by day, and how
// many trips there were between them. No titles, no apps. Kept in the state
// folder, outside the dotfiles; the calendar shows it (TravelMap.qml).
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
    property real since: 0              // since when, 0 while away
    property bool dirty: false

    function key(date) { return Qt.formatDate(date, "yyyy-MM-dd") }
    // Book the time since the last call. The minute clock calls too, so anything
    // much longer than a minute was spent suspended.
    function book(until) {
        const s = Math.min(75, (until - since) / 1000)
        if (since > 0 && here > 0 && s > 0) add(here, s, 0)
        since = until
    }
    function add(ws, seconds, trips) {
        const k = key(new Date()), old = days[k] ?? { t: {}, n: 0 }
        const t = Object.assign({}, old.t, { [ws]: Math.round(10 * ((old.t[ws] ?? 0) + seconds)) / 10 })
        days = Object.assign({}, days, { [k]: { t: t, n: old.n + trips } })
        dirty = true
    }
    onCurrentChanged: {
        if (current <= 0) return        // between two, or a special one on top
        book(Date.now())
        if (here > 0 && here !== current) add(current, 0, 1)
        here = current
    }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: {
            if (root.since > 0) root.book(Date.now())
            if (root.dirty && clock.minutes % 5 === 0) root.save()
        }
    }
    IdleMonitor {
        timeout: root.nap
        respectInhibitors: true         // a film is not idling
        onIsIdleChanged: {
            if (!isIdle) { root.since = Date.now(); return }
            // The nap itself has been booked already; take it back
            root.book(Date.now())
            root.since = 0
            const k = root.key(new Date()), was = root.days[k]?.t[root.here] ?? 0
            root.add(root.here, -Math.min(was, root.nap), 0)
            root.save()
        }
    }

    // ---- the file ----
    FileView {
        id: file
        path: Apps.stateDir + "/metro-travel.json"
        blockLoading: true
        blockWrites: true
        printErrors: false
    }
    Component.onCompleted: {
        try { days = JSON.parse(file.text()) } catch (e) {}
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
