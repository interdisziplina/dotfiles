pragma Singleton
// One workspace shared with the beamer. It lives there; opened on the laptop it moves over,
// so that it can be worked in, and the beamer shows a live copy (Beamer.qml) meanwhile.
// Left again, it goes back. On the beamer nothing of this is to be seen:
//   entering   a still picture of the beamer covers it, the workspace moves, the still
//              fades into the live copy
//   leaving    the copy freezes at once, before the next workspace can get into the
//              picture (LateCopy.qml makes sure); the workspace moves back behind it, and the copy fades away
// Meanwhile the beamer lies far off the laptop's edge, so the mouse cannot stray there. So
// when the beamer gets the focus, somebody asked for the shared workspace.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    PersistentProperties {              // survives a reload, not a restart
        id: kept
        reloadableId: "metro-sharing"
        property int ws: 0              // 0: nothing shared
        property string key: ""         // with which monitor
        property real lost: 0           // since when it is unplugged
        onLoaded: root.follow()
    }
    readonly property int ws: active ? kept.ws : 0
    readonly property bool active: kept.ws > 0 && Displays.mode === "extend" && Displays.several && Displays.key === kept.key
    readonly property string lap: Displays.laptop?.name ?? ""
    readonly property string beam: Displays.others[0]?.name ?? ""

    property string phase: "off"        // off | there | entering | here | leaving
    // Not before it is meant to be seen: when coming back quickly, the last copy may still be fading away
    readonly property bool copying: phase === "entering" && shown || phase === "here"
    property bool still: false          // take a picture of the beamer and show it
    property bool shown: false          // the copy
    // What is only meant for the laptop stops the copy: launcher, control centre, calendar, scratchpad
    property string special: ""         // the scratchpad's name while it is open there
    property var foreign: []            // other programs' popups, such as the symbol picker
    readonly property bool aside: foreign.length > 0 || Sys.launching !== "" || Modes.open || special !== "" || (Sys.bars[lap]?.calendarOpen ?? false)
    property bool held: false
    readonly property bool frozen: held || aside || !copying
    // Said at the station's sign. The beamer never shows that, as its picture has stopped by then.
    property bool stalled: false        // Beamer.qml gets no pictures of the laptop
    readonly property bool paused: (phase === "here" || phase === "entering" && shown) && (aside || stalled)
    // A click on the station closes whatever is in the way (the launcher closes by itself)
    function resume() {
        Modes.open = false
        foreign = []
        const b = Sys.bars[lap]
        if (b) b.calendarOpen = false
        if (special !== "") Hyprland.dispatch("hl.dsp.workspace.toggle_special(" + Displays.quote(special.replace(/^special:/, "")) + ")")
    }
    // Not only heard but also looked up, so that a missed event cannot leave it paused, or running
    onPhaseChanged: if (phase === "here") look.running = true
    Process {
        id: look
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector { onStreamFinished: {
            try { root.special = JSON.parse(text).find(m => m.name === root.lap)?.specialWorkspace?.name ?? "" } catch (e) {}
        } }
    }
    onAsideChanged: if (aside) held = true; else thaw.restart()
    Timer { id: thaw; interval: 450; onTriggered: root.held = root.aside }

    // ---- on and off ----
    function toggle(id) { if (active && kept.ws === id) stop(); else start(id) }
    function start(id) {
        if (!Displays.several || id < 1) return
        if (phase !== "off") stop()
        if (Displays.mode !== "extend") Displays.choose("extend")
        kept.lost = 0; kept.key = Displays.key; kept.ws = id
    }
    function stop() { kept.ws = 0 }
    onActiveChanged: follow()
    function follow() {
        if (active && phase === "off") {
            if (kept.lost > 0 && Date.now() - kept.lost > 300000) { kept.lost = 0; kept.ws = 0; return }
            kept.lost = 0
            phase = "entering"; still = false; shown = false; moved = false; waiting = false; foreign = []
            look.running = true         // the scratchpad may be open already
            run(island())
            settle.go(700, begin)
        } else if (!active && phase !== "off") {
            const wasHere = phase === "here" || phase === "entering"
            settle.stop()
            phase = "off"; still = false; shown = false; waiting = false
            if (kept.ws > 0) kept.lost = Date.now()     // a loose cable: goes on when it is back
            // hyprland.lua says where the monitor belongs, and the next one in that socket
            run(wasHere && Displays.several ? on(beam) + "for i = 1, 10 do if not hl.get_workspace(i) then hl.dispatch(hl.dsp.focus({ workspace = i })) break end end " + on(lap) : "", true)
        }
    }
    function begin() {
        if (Hyprland.monitors.values.find(m => m.name === lap)?.activeWorkspace?.id === kept.ws) {
            run(move(true)); shown = true
            settle.go(700, () => { phase = "here"; check() })
        } else {
            run(move(false)); phase = "leaving"
            settle.go(700, () => { phase = "there"; check() })
        }
    }

    // ---- coming and going ----
    // Called on every change; while something is moving, once more when it has arrived
    function check() {
        const at = Hyprland.monitors.values.find(m => m.name === lap)?.activeWorkspace?.id
        const away = Hyprland.focusedMonitor?.name === beam
        if (phase === "here") {
            if (at !== undefined && at !== kept.ws) leave()
            else if (away) run(on(lap))
        } else if (phase === "there") {
            const on = Hyprland.monitors.values.find(m => m.name === beam)?.activeWorkspace?.id
            if (away && on !== undefined && on !== kept.ws) banish()
            else if (away || at === kept.ws) enter()
        }
    }
    // Something else got onto the beamer: away with it, without taking a picture of it first
    function banish() {
        phase = "leaving"
        run(move(false))
        settle.go(400, () => { phase = "there"; check() })
    }
    function enter() {
        phase = "entering"; moved = false
        still = true                    // Beamer.qml calls covered() when it shows
        settle.go(600, () => { still = false; covered() })     // or without, should there be no picture
    }
    function covered() {
        if (phase !== "entering" || moved) return
        if (Hyprland.focusedMonitor?.name === lap && current() !== kept.ws) {
            // Changed their mind: nothing has moved yet
            settle.stop()
            still = false; phase = "there"
            return
        }
        moved = true
        shown = still                   // with nothing to cover the laptop's slide, the copy waits for its end
        run(move(true))
        settle.go(1100, arrived)        // the laptop's slide takes 0.6 s, and the copy comes late
    }
    property bool moved: false          // the workspace is on its way to the laptop
    property bool waiting: false        // for something to close, as there is no copy to show yet
    onFrozenChanged: if (!frozen && waiting) { waiting = false; settle.go(500, arrived) }
    function arrived() {
        waiting = false
        if (current() === kept.ws) {
            if (frozen && still) { waiting = true; return }
            still = false; shown = true; phase = "here"; check()
            return
        }
        // Gone again already: the still picture stays until the workspace is back behind it
        phase = "leaving"; shown = false
        run(move(false))
        settle.go(750, () => { still = false; phase = "there"; check() })
    }
    function leave() {
        phase = "leaving"
        run(move(false))
        settle.go(750, () => { shown = false; phase = "there"; check() })
    }
    Timer {
        id: settle
        property var then: null
        function go(ms, f) { then = f; interval = ms; restart() }
        onTriggered: then()
    }
    Connections {
        target: Hyprland
        enabled: root.active
        function onRawEvent(e) {
            const d = e.data.split(",")
            if (e.name === "workspacev2") {
                Qt.callLater(root.check)
                if (root.phase === "entering" && (root.still || !root.shown)) { if (root.moved) settle.restart() }     // let it come to rest first
                else if (root.copying && Number(d[0]) !== kept.ws && Hyprland.focusedMonitor?.name !== root.beam) root.leave()
            }
            else if (e.name === "activespecial") { if (d[d.length - 1] === root.lap) root.special = d[0]; look.running = true }
            else if (e.name === "openlayer") { if (!/^(metro-|hyprpaper$)/.test(e.data)) root.foreign = [...root.foreign, e.data] }
            else if (e.name === "closelayer") { const i = root.foreign.indexOf(e.data); if (i >= 0) root.foreign = root.foreign.filter((x, k) => k !== i) }
            else if (e.name === "focusedmonv2") Qt.callLater(root.check)
            else if (e.name === "configreloaded") again.restart()
        }
    }
    Timer { id: again; interval: 300; onTriggered: if (root.active) root.run(root.island()) }

    // Nobody touches the keys during a long slide. hypridle respects this, and it ends with
    // the bar or the sharing, whichever is first.
    Process {
        running: root.active
        stdinEnabled: true
        command: ["systemd-inhibit", "--what=idle", "--mode=block", "--who=Metro bar", "--why=Sharing a workspace", "cat"]
    }

    // ---- what Hyprland is told, in one go, so that nothing in between is ever drawn ----
    // (Workspaces with a name instead of a number have no id.)
    readonly property int far: 20000    // where the beamer is put; also known to move_workspace_to_other_monitor.sh
    function on(name) { return "hl.dispatch(hl.dsp.focus({ monitor = " + Displays.quote(name) + " })) " }
    function move(here) {
        const l = Displays.quote(lap), b = Displays.quote(beam), w = kept.ws
        return "local c = hl.get_cursor_pos() "
            + "for _, w in ipairs(hl.get_workspaces()) do if w.monitor and w.monitor.name == " + b + " and (w.id or 0) > 0 and w.id ~= " + w
            + " then hl.dispatch(hl.dsp.workspace.move({ workspace = w.id, monitor = " + l + " })) end end "
            + (here ? on(beam) + 'hl.dispatch(hl.dsp.focus({ workspace = "name:beamer" })) '
                    + "if hl.get_workspace(" + w + ") then hl.dispatch(hl.dsp.workspace.move({ workspace = " + w + ", monitor = " + l + " })) end "
                    + on(lap) + "hl.dispatch(hl.dsp.focus({ workspace = " + w + " })) "
                    : "if hl.get_workspace(" + w + ") then hl.dispatch(hl.dsp.workspace.move({ workspace = " + w + ", monitor = " + b + " })) end "
                    + on(beam) + "hl.dispatch(hl.dsp.focus({ workspace = " + w + " })) " + on(lap))
            // Changing monitors puts the mouse in the middle; it belongs where it was
            + "if c and c.x < 15000 then hl.dispatch(hl.dsp.cursor.move({ x = c.x, y = c.y })) end"
    }
    // Far away, and as wide as the laptop's screen in the units windows are measured in, so
    // that windows look the same on both; only if that is a scale Hyprland can do.
    function island() {
        const m = Displays.others[0], l = Displays.laptop
        const s = m.width / (l.width / l.scale)
        const fits = Math.abs(120 * s - Math.round(120 * s)) < 0.001 && Math.abs(m.height / s - Math.round(m.height / s)) < 0.001
        return Displays.rule(m, "mode = " + Displays.quote(m.width + "x" + m.height + "@" + m.refreshRate.toFixed(2)) + ', position = "' + far + 'x0", scale = ' + (fits ? s : m.scale).toFixed(6))
    }
    function run(lua, reload) {
        Quickshell.execDetached(["sh", "-c", '[ -n "$1" ] && hyprctl eval "$1"; [ -n "$2" ] && hyprctl reload', "sh", lua, reload ? "yes" : ""])
    }

    IpcHandler {
        target: "sharing"
        // Super+Shift+M. Shares the workspace in view on the laptop; once more ends it, from
        // any workspace, so that a wrong key never puts another one on the beamer.
        function toggle(): string { if (root.active) root.stop(); else root.start(root.current()); return root.active ? "sharing workspace " + kept.ws : "not sharing" }
    }
    function current() { return Hyprland.monitors.values.find(m => m.name === lap)?.activeWorkspace?.id ?? 0 }
}
