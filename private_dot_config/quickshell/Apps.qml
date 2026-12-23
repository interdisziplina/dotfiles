pragma Singleton
// What the launcher knows: installed apps, how often each is started, which
// are running, and how to rank them.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    readonly property string stateDir: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"

    readonly property var all: {
        const seen = {}, out = []
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay || !e.name) continue
            const old = seen[e.name]
            if (old === undefined) { seen[e.name] = out.length; out.push(e) }
            else if (!out[old].icon && e.icon) out[old] = e     // same name twice: prefer the one with an icon
        }
        return out
    }

    // ---- how often each app was started, by name ----
    FileView {
        id: file
        path: root.stateDir + "/metro-launcher.json"
        printErrors: false
        blockLoading: true
        JsonAdapter { id: saved; property var counts: ({}) }
    }
    // Years of habit from tofi count too (read only, never changed).
    property var before: ({})
    FileView {
        path: root.stateDir + "/tofi-drun-history"
        printErrors: false
        onLoaded: {
            const c = {}
            for (const l of text().split("\n")) {
                const m = l.match(/^(\d+) (.+)$/)
                if (m) c[m[2]] = Number(m[1])
            }
            root.before = c
        }
    }
    function count(e) { return (saved.counts[e.name] ?? 0) + (before[e.name] ?? 0) }

    // ---- search ----
    function plain(s) { return (s ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() }
    function match(q, text) {           // 0 = no match, higher = better
        const t = plain(text)
        if (!t) return 0
        if (t === q) return 100
        if (t.startsWith(q)) return 90
        const words = t.split(/[^\p{L}\p{N}]+/u).filter(Boolean)
        if (words.some(w => w.startsWith(q))) return 75
        if (q.length > 1 && words.map(w => w[0]).join("").startsWith(q)) return 65  // initials
        if (t.includes(q)) return 55
        let i = 0                       // letters in order, starting at a word
        if (q.length > 1 && words.some(w => w[0] === q[0])) for (const ch of t) if (ch === q[i]) i++
        return i === q.length ? 25 : 0
    }
    function search(query, limit) {
        const q = plain(query.trim())
        const scored = []
        for (const e of all) {
            let s = 30
            if (q) {
                s = Math.max(match(q, e.name), 0.6 * match(q, e.genericName),
                             ...(e.keywords ?? []).map(k => match(q, k) >= 75 ? 40 : 0))
                if (s === 0) continue
            }
            scored.push({ e: e, m: s, s: s + 6 * Math.log2(1 + count(e)) })
        }
        // Loose letter matches only when there is nothing better
        const good = scored.filter(x => x.m > 25)
        if (good.length) scored.splice(0, scored.length, ...good)
        scored.sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
        return scored.slice(0, limit).map(x => x.e)
    }

    // ---- running and starting ----
    function windowOf(e) {
        const ids = [e.id, e.startupClass, e.icon].filter(Boolean).map(s => s.toLowerCase().replace(/\.desktop$/, ""))
        return Hyprland.toplevels.values.find(t => {
            const id = (t.wayland?.appId ?? "").toLowerCase()
            return id !== "" && (ids.includes(id) || DesktopEntries.heuristicLookup(t.wayland.appId)?.name === e.name)
        }) ?? null
    }
    function command(e) {
        const quote = s => "'" + s.replace(/'/g, "'\\''") + "'"
        const cmd = (e.runInTerminal ? ["kitty", "-e"] : []).concat(Array.from(e.command)).map(quote).join(" ")
        return e.workingDirectory ? "cd " + quote(e.workingDirectory) + " && " + cmd : cmd
    }
    function start(e) {
        const c = Object.assign({}, saved.counts)
        c[e.name] = (c[e.name] ?? 0) + 1
        saved.counts = c
        file.writeAdapter()
        Sys.launch(command(e))
    }
}
