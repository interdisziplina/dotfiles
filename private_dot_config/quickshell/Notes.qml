pragma Singleton
// Notifications: the server, what is on screen, and what was missed.
// Nothing is written to disk. From a terminal or a key binding:
//   qs ipc call notes dismiss | clear | dnd
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications

Singleton {
    id: root
    readonly property int maxShown: 4
    // Every notification is an Entry (see there). It lives in popups while it is on
    // screen, then either in missed or nowhere:
    //   arrives -> show -> popups -> leave -> miss (time ran out) or discard (dismissed)
    property var popups: []             // newest first, including those animating out
    property var missed: []             // newest first, 30 at most; listed under the calendar
    property alias dnd: keep.dnd        // "Quiet": everything but urgent ones goes straight to missed
    PersistentProperties {              // survives a reload, not a restart
        id: keep
        reloadableId: "metro-notes"
        property bool dnd: false
    }
    readonly property var standing: popups.filter(e => !e.leaving)
    readonly property bool critical: standing.some(e => e.critical || e.through)   // may cover fullscreen windows
    property var screen: null           // the one in use when the first card came
    readonly property color lineColor: standing[0]?.critical ? Theme.red : Theme.tint(0.97, Theme.lineB)

    NotificationServer {
        keepOnReload: true
        bodySupported: true; bodyMarkupSupported: true; bodyHyperlinksSupported: true
        actionsSupported: true; imageSupported: true; persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            const e = entry.createObject(root, { n: n })
            e.read()
            if (n.lastGeneration) root.miss(e)      // left over from before a reload
            else root.show(e)
        }
    }
    Component {
        id: entry
        Entry { id: self; onRefreshed: root.show(self) }
    }

    // Also called again when the app changes the text of one already shown
    function show(e) {
        missed = missed.filter(x => x !== e)
        if (popups.includes(e)) { e.leaving = false; return }
        if (dnd && !e.critical && !e.through || Sharing.copying && e.n) return miss(e)
        if (standing.length === 0)
            screen = Quickshell.screens.find(s => s.name === (Sharing.active ? Sharing.lap : Hyprland.focusedMonitor?.name)) ?? Quickshell.screens[0]
        e.leaving = false; e.left = e.total
        // urgent ones stay on top, so they never end up behind "+n more"
        const urgent = popups.filter(x => x.critical), rest = popups.filter(x => !x.critical)
        popups = e.critical ? [e].concat(urgent, rest) : urgent.concat([e], rest)
    }
    // While the beamer shows a copy of the laptop, messages from apps are nobody else's business
    Connections { target: Sharing; function onCopyingChanged() { if (Sharing.copying) root.standing.filter(e => e.n).forEach(e => root.leave(e, true)) }
        function onActiveChanged() { if (Sharing.active) root.screen = Quickshell.screens.find(s => s.name === Sharing.lap) ?? null }      // with what is standing already
    }
    // The bar's own messages: they stay until dismissed
    function post(props) {
        const e = entry.createObject(root, Object.assign({ total: 0, keep: false, through: true }, props))
        show(e)
        return e
    }
    // File under missed, unless it is not worth keeping
    function miss(e) {
        if (!e.keep || !e.n) return discard(e)
        const all = [e].concat(missed.filter(x => x !== e))
        missed = all.slice(0, 30)
        all.slice(30).forEach(discard)
    }
    // For good: tell the app, and destroy it once its card is surely gone
    function discard(e) {
        const n = e.n
        e.n = null
        if (n) n.dismiss()
        e.destroy(1000)
    }
    // Let the card animate out, then file it under missed or throw it away.
    function leave(e, asMissed) {
        if (e.leaving) return
        e.leaving = true
        popups = popups.slice()
        later.createObject(root, { e: e, asMissed: asMissed })
    }
    Component {
        id: later
        Timer {
            property var e
            property bool asMissed
            interval: 320; running: true
            onTriggered: {
                if (e && e.leaving) {
                    root.popups = root.popups.filter(x => x !== e)
                    e.leaving = false
                    if (asMissed) root.miss(e); else root.discard(e)
                }
                destroy()
            }
        }
    }
    // Done with it, wherever it is
    function dismiss(e) {
        if (popups.includes(e)) return leave(e, false)
        missed = missed.filter(x => x !== e)
        discard(e)
    }
    function drop(e) {                  // withdrawn by the app, or already handled
        if (popups.includes(e)) leave(e, false)
        else if (missed.includes(e)) { missed = missed.filter(x => x !== e); e.destroy(1000) }
    }
    function clear() { const all = missed; missed = []; all.forEach(discard) }

    // Click: the app's own default action, and bring its window forward.
    function open(e) {
        if (e.run) e.run()
        if (e.n) {
            const ids = [e.n.desktopEntry, e.n.appName].filter(Boolean).map(s => s.toLowerCase())
            const win = Hyprland.toplevels.values.find(t => {
                const id = (t.wayland?.appId ?? "").toLowerCase()
                return id && ids.some(x => id === x || id.split(".").pop() === x.split(".").pop())
            })
            e.n.actions.find(a => a.identifier === "default")?.invoke()
            if (win) Sys.focusWindow(win)
        }
        dismiss(e)
    }

    // One slow clock for all countdowns, running only while something counts.
    Timer {
        interval: 66; repeat: true
        running: root.standing.slice(0, root.maxShown).some(e => e.total > 0 && !e.paused)
        onTriggered: {
            for (const e of root.standing.slice(0, root.maxShown)) {
                if (e.total === 0 || e.paused) continue
                e.left -= 0.066
                if (e.left <= 0) root.leave(e, true)
            }
        }
    }

    // ---- battery ----
    // A warning at 15 % and another at 5 %; each goes when plugged in
    readonly property int batteryLevel: !Sys.batteryKnown || Sys.plugged ? 0 : Sys.battery <= 5 ? 2 : Sys.battery <= 15 ? 1 : 0
    property int lastLevel: 0           // 0 fine, 1 low, 2 nearly empty
    property var batteryEntry: null
    onBatteryLevelChanged: {
        if (batteryEntry && batteryLevel !== lastLevel) { leave(batteryEntry, false); batteryEntry = null }
        if (batteryLevel > lastLevel) {
            batteryEntry = entry.createObject(root, {
                app: "Battery", glyph: Theme.glyph(0xF0083), critical: true, total: 0, keep: false,
                summary: batteryLevel === 2 ? "Battery nearly empty: " + Sys.battery + "%" : "Battery low: " + Sys.battery + "%",
                body: batteryLevel === 2 ? "Plug in now, or save your work." : "Time to look for a charger."
            })
            show(batteryEntry)
        }
        lastLevel = batteryLevel
    }

    IpcHandler {
        target: "notes"
        function dismiss(): void { if (root.standing.length) root.dismiss(root.standing[0]) }
        function clear(): void { root.popups.forEach(e => { e.keep = false; root.dismiss(e) }); root.clear() }
        function dnd(): string { root.dnd = !root.dnd; return root.dnd ? "do not disturb: on" : "do not disturb: off" }
    }
}
