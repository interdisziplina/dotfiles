pragma Singleton
// What was copied, for the launcher: ' lists it. Kept by cliphist in a folder in
// memory, so it is gone after a restart. The list is read only while it is shown.
//   db      the history       apps     which app each came from: id, checksum, app
//   first   leave out what is on the clipboard at the start
//   own     the launcher itself is about to copy       paused   record nothing
//   thumbs  small pictures, only while the list is shown
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    // One per session, so that a nested one keeps to itself
    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") + "/metro-clips-" + Quickshell.env("WAYLAND_DISPLAY")
    readonly property string db: "cliphist -db-path " + Apps.quote(dir + "/db")

    property bool shown: false          // set by the launcher
    property bool loaded: false
    property bool paused: false
    property bool sure: false           // clearing takes a second Enter
    property var all: []
    property var thumbs: ({})           // id -> picture file
    property int from: 0                // scrolled down by so many
    property int more: 0                // and so many below
    onShownChanged: {
        from = 0; sure = false
        if (shown) { reader.running = true; return }
        loaded = false; all = []; thumbs = {}
        Quickshell.execDetached(["rm", "-rf", dir + "/thumbs"])
    }

    // ---- recording ----
    Process {
        id: recorder
        running: true
        command: ["sh", "-c", 'mkdir -p -m 700 "$1" && touch "$1/first" && exec setpriv --pdeathsig TERM wl-paste --watch "$2" "$1"',
                  "sh", root.dir, Quickshell.shellDir + "/clips.sh"]
        onExited: again.start()
    }
    Timer { id: again; interval: 10000; onTriggered: recorder.running = true }
    function pause(yes) {
        paused = yes
        Quickshell.execDetached([yes ? "touch" : "rm", ...(yes ? [] : ["-f"]), dir + "/paused"])
    }

    // ---- reading ----
    Process {
        id: reader
        command: ["sh", "-c", 'cd "$1" && { [ -e paused ] && echo paused || echo on; } && { cat apps 2>/dev/null; echo --; } && [ -e db ] && cliphist -db-path db -preview-width 300 list', "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.shown) return
                const rows = text.split("\n")
                root.paused = rows.shift() === "paused"
                const apps = {}
                for (let r; rows.length && (r = rows.shift()) !== "--";) { const f = r.split("\t"); apps[f[0]] = f[2] }
                root.all = rows.filter(Boolean).map(r => root.parse(r, apps))
                root.loaded = true
            }
        }
    }
    // A row of cliphist's list -> a result for the launcher
    function parse(row, apps) {
        const cut = row.indexOf("\t"), id = row.slice(0, cut), text = row.slice(cut + 1)
        const c = { action: true, clip: true, id: id, name: text.trim() || "(blank)", genericName: "", glyph: Theme.glyph(0xF09A8), type: "text/plain", picture: false,
                    app: apps[id] ?? "", appName: apps[id] ? DesktopEntries.heuristicLookup(apps[id])?.name ?? apps[id].split(".").pop() : "" }
        const image = text.match(/^\[\[ binary data (.+?) (\w+) (\d+)x(\d+) \]\]$/)
        if (image) Object.assign(c, { name: "Picture", genericName: image[3] + " × " + image[4] + " · " + image[1], glyph: Theme.glyph(0xF021F), type: "", picture: true })
        else if (text.startsWith("[[ binary data")) Object.assign(c, { name: "Data", genericName: text.slice(15, -3), glyph: Theme.glyph(0xF0214), type: "" })
        else if (/^file:\/\/\//.test(text)) {
            const files = text.trim().split(/\s+/)
            let path = files[0].slice(7)
            try { path = decodeURIComponent(path) } catch (e) {}
            const at = path.lastIndexOf("/")
            Object.assign(c, { name: path.slice(at + 1) || path, type: "text/uri-list", glyph: Theme.glyph(0xF0219),
                               genericName: files.length > 1 ? "and " + (files.length - 1) + " more" : Places.short(path.slice(0, at) || "/") })
        }
        else if (/^https?:\/\/\S+$/.test(text.trim())) c.glyph = Theme.glyph(0xF0337)
        c.run = () => root.take(c)
        return c
    }
    // The part of the list in view. The controls stay at the end of it, except in a search.
    function search(query, limit) {
        if (!loaded) return []
        const words = Apps.plain(query).split(/\s+/).filter(Boolean)
        const found = all.filter(c => { const t = Apps.plain(c.name + " " + c.genericName + " " + c.appName); return words.every(w => t.includes(w)) })
        const room = words.length ? limit : limit - controls.length
        const start = Math.max(0, Math.min(from, found.length - room))
        more = Math.max(0, found.length - room - start)
        const seen = found.slice(start, start + room)
        const missing = seen.filter(c => c.picture && !thumbs[c.id]).map(c => c.id)
        if (missing.length) Qt.callLater(develop, missing)
        return words.length ? seen : seen.concat(controls)
    }
    readonly property var controls: (all.length ? [{
        action: true, stay: !sure, id: "clear", glyph: Theme.glyph(0xF01B4), name: sure ? "Really clear it all?" : "Clear history",
        genericName: sure ? "Enter again" : all.length + (all.length === 1 ? " entry" : " entries"), run: () => { if (sure) clear(); else sure = true }
    }] : []).concat([{
        action: true, stay: true, id: "pause", glyph: Theme.glyph(paused ? 0xF040A : 0xF03E4), name: paused ? "Resume history" : "Pause history",
        genericName: paused ? "nothing is being kept" : all.length ? "before copying something private" : "nothing copied yet", run: () => pause(!paused)
    }])
    function scroll(d) {                // false at the end
        if (d > 0 ? more <= 0 : from <= 0) return false
        from += d
        return true
    }

    // ---- small pictures, in memory too ----
    function develop(ids) {
        if (dark.running || !shown) return
        dark.ids = ids
        dark.running = true
    }
    Process {
        id: dark
        property var ids: []
        command: ["sh", "-c", 'cd "$1" && mkdir -p -m 700 thumbs && shift && for id; do cliphist -db-path db decode "$id" > "thumbs/$id"; done', "sh", root.dir, ...ids]
        onExited: {
            if (!root.shown) { Quickshell.execDetached(["rm", "-rf", root.dir + "/thumbs"]); return }
            const t = Object.assign({}, root.thumbs)
            for (const id of ids) t[id] = "file://" + root.dir + "/thumbs/" + id
            root.thumbs = t
        }
    }

    // ---- doing ----
    // For anything the launcher copies itself: the window behind it had no part in it
    function copy(cmd) { Sys.launch("touch " + Apps.quote(dir + "/own") + "; " + cmd) }
    // Copy it again
    function take(c) {
        copy(db + " decode " + c.id + " | wl-copy" + (c.type ? " --type " + c.type : ""))
        Notes.post({ app: "Launcher", glyph: Theme.glyph(0xF014C), summary: "Copied again", total: 3, through: false })
    }
    // Forget it, for good: scrub.py wipes what cliphist leaves behind in the file
    function remove(c) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\t\\n" "$2" | cliphist -db-path "$1/db" delete; sed -i "/^$2\t/d" "$1/apps"; exec "$3" "$1/db"', "sh", dir, c.id, Quickshell.shellDir + "/scrub.py"])
        all = all.filter(x => x !== c)
    }
    function clear() {                  // the file itself, so that nothing lingers in it
        Quickshell.execDetached(["rm", "-rf", dir + "/db", dir + "/apps", dir + "/thumbs"])
        all = []; sure = false
    }
}
