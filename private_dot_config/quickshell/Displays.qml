pragma Singleton
// A second screen: next to the laptop's, a mirror of it, or one of the two alone. The choice
// is remembered for each monitor, and made again when that monitor is plugged in.
//   qs ipc call displays set extend | mirror | laptop | external
// "extend" is whatever hyprland.lua says. The other three are put on top of that at runtime,
// so reloading Hyprland's config leads back from any of them.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    readonly property string builtin: "eDP"
    property var all: []                // as hyprctl lists them, those switched off included
    readonly property var laptop: all.find(m => m.name.startsWith(builtin)) ?? null
    readonly property var others: laptop ? all.filter(m => m !== laptop && m.name !== "FALLBACK") : []
    readonly property bool several: others.length > 0
    readonly property string names: others.map(m => m.model || m.name).join(" + ")
    // What is plugged in, whichever socket it is in; several at once are remembered together
    readonly property string key: others.map(m => m.description || m.name).sort().join(" + ")

    readonly property string mode: !several ? "extend" : laptop.disabled ? "external"
        : others.every(m => m.disabled) ? "laptop" : others.some(m => m.mirrorOf !== "none") ? "mirror" : "extend"
    readonly property string wanted: trial !== "" && trial === key ? "external" : several ? saved.modes[key] ?? "extend" : "extend"

    FileView {
        id: file
        path: Apps.stateDir + "/metro-displays.json"
        printErrors: false
        blockLoading: true
        JsonAdapter {
            id: saved
            property var modes: ({})    // key -> mode
        }
    }

    function choose(m) {
        if (!several || !["extend", "mirror", "laptop", "external"].includes(m)) return
        Modes.open = false              // its screen may be about to go
        Sharing.stop()
        endTrial()
        // The laptop's screen goes off only on trial, in case the other one shows nothing
        if (m === "external" && wanted !== m) trial = key
        else remember(m)
        tries = 0
        apply()
    }
    function remember(m) { saved.modes = Object.assign({}, saved.modes, { [key]: m }); file.writeAdapter() }

    // ---- the trial: back to how it was, unless somebody says that it is fine ----
    property string trial: ""           // for which key; not kept over a reload, which ends it too
    property var note: null
    function endTrial() {
        trial = ""
        if (note && Notes.popups.includes(note)) Notes.dismiss(note)
        note = null
    }
    function keep() {
        if (trial === "" || trial !== key) return
        remember("external")
        endTrial()
    }
    onModeChanged: if (mode === "external" && trial !== "" && !note)
        note = Notes.post({ app: "Screens", glyph: Theme.glyph(0xF0379), summary: "Leave the laptop screen off?",
                            body: "Click here to leave it off. Otherwise it comes back on in a moment.", total: 20, run: root.keep })
    Timer {
        running: root.trial !== "" && !(root.note?.paused ?? false)
        interval: 20000
        onTriggered: { root.endTrial(); root.tries = 0; root.apply() }
    }

    // ---- making it so ----
    property int tries: 0               // in a row, so that it can never go round in circles
    onKeyChanged: { tries = 0; if (trial !== "" && trial !== key) endTrial() }
    // As text in Lua. A monitor says itself what it is called, so nothing in it may count as code.
    function quote(s) { return '"' + s.replace(/[\x00-\x1f]/g, "").replace(/[\\"]/g, "\\$&") + '"' }
    function rule(m, how) { return "hl.monitor({ output = " + quote(m.name) + ", " + how + " })" }
    function apply() {
        if (!laptop || (several ? mode === wanted : !laptop.disabled)) { tries = 0; return }
        if (tries++ >= 3) { console.warn("screens stay as", mode, "instead of", wanted); return }
        if (mode !== "extend" || !several) act.exec(["hyprctl", "reload"])
        else if (wanted === "mirror") act.exec(["hyprctl", "eval", others.map(m => rule(m, "mirror = " + quote(laptop.name))).join(" ")])
        else if (wanted === "laptop") act.exec(["hyprctl", "eval", others.map(m => rule(m, "disabled = true")).join(" ")])
        else if (wanted === "external") act.exec(["hyprctl", "eval",
            // First of all, for when the monitor is unplugged: Hyprland itself then brings the
            // laptop's screen back, even if there is no bar. The reload also removes this again.
            'if not metro_guard then metro_guard = true; hl.on("monitor.removed", function(m) if m.name ~= ' + quote(laptop.name) + ' then hl.exec_cmd("hyprctl reload") end end) end '
            + rule(laptop, "disabled = true")])
    }
    Process { id: act; onExited: soon.restart() }       // mirroring is not announced, so look

    // ---- what is there ----
    Component.onCompleted: look.running = true
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (["monitoraddedv2", "monitorremovedv2", "configreloaded"].includes(e.name)) soon.restart() }
    }
    Connections { target: Modes; function onOpenChanged() { if (Modes.open) look.running = true } }
    Timer { id: soon; interval: 500; onTriggered: look.running = true }      // several events come together
    Process {
        id: look
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector { onStreamFinished: {
            let list
            try { list = JSON.parse(text) } catch (e) { return }
            const was = root.mode
            if (JSON.stringify(list.map(root.gist)) !== JSON.stringify(root.all.map(root.gist))) root.all = list
            // Rules belong to the socket, so what was meant for one monitor must not wait for the next
            const left = !root.several && (was === "laptop" || was === "mirror")
            const stray = !Sharing.active && Sharing.phase === "off" && list.some(m => m.x >= Sharing.far) && root.tries++ < 3
            if (left || stray) { act.exec(["hyprctl", "reload"]); return }
            if (!act.running) root.apply()
        } }
    }
    function gist(m) { return [m.name, m.description, m.disabled, m.mirrorOf] }

    IpcHandler {
        target: "displays"
        function set(mode: string): string { root.choose(mode); return root.several ? root.names + ": " + root.wanted : "only one screen" }
    }
}
