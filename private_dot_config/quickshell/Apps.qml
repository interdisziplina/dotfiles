pragma Singleton
// What the launcher knows: installed apps, how often each is started, which
// are running, and how to rank them. destinations() is what it asks for its list.
//
// Results are of three kinds, told apart by their properties:
//   a desktop entry    an installed app
//   place: true        a file or folder (Places.qml): path, name, where, mime, folder
//   action: true       anything else with run(): a sum, a copy, a file action
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    // Where what is remembered goes: outside the dotfiles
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
    // Without accents and in lower case, so that "uber" finds "Über"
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
    // Scored by how well the name fits (m), plus a little for habit (s)
    function search(query, limit) { return ranked(query).slice(0, limit).map(x => x.e) }
    // extra: apps to search as well, though menus hide them; these also go by their id
    function ranked(query, extra) {
        const q = plain(query.trim())
        const scored = []
        const more = extra ?? []
        for (const e of more.concat(all.filter(e => !more.some(m => m.id === e.id || (m.name === e.name && m.icon === e.icon))))) {
            let s = 30
            if (q) {
                s = Math.max(match(q, e.name), 0.6 * match(q, e.genericName),
                             e.action && q === e.id ? 150 : more.includes(e) ? 0.9 * match(q, e.id.split(".").pop()) : 0,
                             ...(e.keywords ?? []).map(k => match(q, k) >= 75 ? 40 : 0))
                if (s === 0) continue
            }
            scored.push({ e: e, m: s, s: s + 6 * Math.log2(1 + count(e)) })
        }
        // Loose letter matches only when there is nothing better
        const good = scored.filter(x => x.m > 25)
        if (good.length) scored.splice(0, scored.length, ...good)
        scored.sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
        return scored
    }
    // Apps and places together. A leading "/" asks for places only. Apps that fit
    // the name come first, then places; both get a few rows if they have any.
    function destinations(query, limit) {
        if (query.startsWith("/")) return Places.search(query).slice(0, limit).map(x => x.e)
        if (query.startsWith("'")) return Clips.search(query.slice(1), limit + 2)
        if (!query.trim()) return search(query, limit)
        if (Calc.entry) limit--
        const places = Places.search(query)
        const apps = ranked(query).filter(x => x.m > 25 || !places.length)
        const kept = apps.slice(0, Math.max(limit - places.length, limit - 3))
        const tier = x => x.e.place ? (x.m >= 90 ? 2 : 0) : (x.m >= 60 ? 3 : 1)
        const rest = kept.concat(places.slice(0, limit - kept.length))
                   .map((x, i) => ({ e: x.e, t: tier(x), i: i }))
                   .sort((a, b) => b.t - a.t || a.i - b.i).map(x => x.e)
        return Calc.entry ? [Calc.entry].concat(rest) : rest
    }

    // ---- running and starting ----
    // An open window of this app, or null. Its class may be the id, the startup class or the icon.
    function windowOf(e) {
        const ids = [e.id, e.startupClass, e.icon].filter(Boolean).map(s => s.toLowerCase().replace(/\.desktop$/, ""))
        return Hyprland.toplevels.values.find(t => {
            const id = (t.wayland?.appId ?? "").toLowerCase()
            return id !== "" && (ids.includes(id) || DesktopEntries.heuristicLookup(t.wayland.appId)?.name === e.name)
        }) ?? null
    }
    // For the shell. Everything that was not written in these files goes through it.
    function quote(s) { return "'" + s.replace(/'/g, "'\\''") + "'" }
    // The shell command that starts it
    function command(e) {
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
