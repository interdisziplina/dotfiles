pragma Singleton
// Recently used files and folders for the launcher, and the apps to open them
// with. places.py collects them each time the launcher opens, never in between.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    property var all: []                // { path, name, where, mime, folder, time, score, place: true }
    property var kinds: ({})            // mime type -> { usual, apps }
    property string browser: "firefox"

    // ---- what was opened from here ----
    FileView {
        id: file
        path: Apps.stateDir + "/metro-places.json"
        printErrors: false
        blockLoading: true
        JsonAdapter {
            id: saved
            property var opened: ({})   // path -> last time, in seconds
            property var usual: ({})    // mime type -> app picked with Ctrl+Enter
            property var picks: ({})    // mime type -> app -> how often
        }
    }

    // ---- the list ----
    function refresh() { if (!reader.running) reader.running = true }
    Process {
        id: reader
        command: [Quickshell.shellDir + "/places.py", ...Object.keys(saved.opened)]
        stdout: StdioCollector {
            property string last: ""        // the same as last time: keep the list, and its icons, as they are
            onStreamFinished: {
                if (!text || text === last) return
                last = text
                const d = JSON.parse(text)
                root.kinds = d.kinds
                root.browser = d.browser || "firefox"
                root.all = d.places.map(p => {
                    const cut = p.path.lastIndexOf("/")
                    return Object.assign(p, { place: true, name: p.path.slice(cut + 1), where: root.short(p.path.slice(0, cut) || "/") })
                })
            }
        }
    }
    // Paths as shown, with ~ for the home folder
    function short(p) { return p === home || p.startsWith(home + "/") ? "~" + p.slice(home.length) : p }
    function lastUsed(p) { return Math.max(p.time, saved.opened[p.path] ?? 0) }

    // Every word has to be somewhere in the path, at least one in the name itself.
    function search(query) {
        const words = Apps.plain(query).split(/[\s\/]+/).filter(Boolean)
        const now = Date.now() / 1000, out = []
        for (const p of all) {
            const last = lastUsed(p)
            if (!words.length) {        // just the latest
                if (last > 0) out.push({ e: p, m: 30, s: last })
                continue
            }
            const path = Apps.plain(p.where)
            let named = Apps.match(words.join(" "), p.name)
            if (named < 55 && words.length > 1) {
                const each = words.map(w => Apps.match(w, p.name)).map(m => m > 25 ? m : 0)
                named = words.every((w, i) => each[i] || path.includes(w)) ? 0.8 * Math.max(...each) : 0
            }
            if (named <= 25) continue
            const days = Math.max(0, now - last) / 86400
            out.push({ e: p, m: named, s: named + 25 / (1 + days / 7) + 3 * Math.log2(1 + p.score) })
        }
        return out.sort((a, b) => b.s - a.s || a.e.path.length - b.e.path.length)
    }
    function glyphOf(p) {
        const m = p?.mime ?? ""
        return Theme.glyph(m === "inode/directory" ? 0xF024B : m === "application/pdf" ? 0xF0226
            : m.startsWith("image/") ? 0xF021F : m.startsWith("audio/") ? 0xF0223 : m.startsWith("video/") ? 0xF022B
            : /zip|compressed|tar|rar/.test(m) ? 0xF05C4
            : /spreadsheet|excel|csv/.test(m) ? 0xF021B : /presentation|powerpoint/.test(m) ? 0xF0227
            : /^text\/(x-|html|css)|json|xml$|javascript|script/.test(m) ? 0xF022E : 0xF0219)
    }

    // ---- which app ----
    // Desktop ids come with or without ".desktop"
    function app(id) {
        DesktopEntries.applications.values.length   // re-run once the app list has loaded
        return id ? DesktopEntries.byId(id.replace(/\.desktop$/, "")) : null
    }
    // Picked here with Ctrl+Enter, else the desktop's default, else the browser
    function usual(p) {
        if (!p) return null
        return app(saved.usual[p.mime]) ?? app(kinds[p.mime]?.usual) ?? app(browser)
    }
    // The usual one, then those picked before, those made for it, and a few that take anything
    function appsFor(p, query, limit) {
        if (!p) return []
        const picks = saved.picks[p.mime] ?? {}, first = usual(p), seen = {}, out = []
        const handy = p.folder ? [browser, "kitty", "code", "code-oss", "codium"] : [browser, "code", "code-oss", "codium", "org.neovim.nvim"]
        const before = Object.keys(picks).sort((a, b) => picks[b] - picks[a])
        for (const e of [first, ...before.map(app), ...handy.slice(0, 1).map(app), ...(kinds[p.mime]?.apps ?? []).map(app), ...handy.map(app)]) {
            const same = e ? e.name + "\n" + e.icon : ""      // some apps have an entry per type
            if (!e || seen[same]) continue
            seen[same] = true
            out.push(e)
        }
        // Viewers like feh are hidden from menus, but not here
        const acts = actionsFor(p)
        if (query.trim()) return Apps.ranked(query, out.concat(acts)).slice(0, limit).map(x => x.e)
        // The takers of anything stay in view even when many apps know the type
        const room = limit - acts.length
        const extra = out.slice(room).filter(e => handy.some(h => app(h)?.id === e.id))
        return out.slice(0, room - extra.length).concat(extra, acts)
    }

    // ---- other things to do with it, listed after the apps ----
    function actionsFor(p) {
        const quote = Apps.quote, folder = p.path.replace(/\/[^\/]*$/, "") || "/"
        const act = (id, glyph, name, detail, keywords, run) =>
            ({ action: true, id: id, glyph: Theme.glyph(glyph), name: name, genericName: detail, keywords: keywords, run: run })
        const copied = what => Notes.post({ app: "Launcher", glyph: Theme.glyph(0xF014C), summary: what + " copied", body: p.name.replace(/&/g, "&amp;").replace(/</g, "&lt;"), total: 3, through: false })
        const out = [
            act("show", 0xF0770, "Show in folder", p.where, ["reveal", "directory", "locate"], () => Sys.launch(showCommand(p))),
            act("path", 0xF0337, "Copy path", "as text", ["clipboard", "location"], () => {
                Clips.copy("wl-copy -- " + quote(p.path)); copied("Path")
            }),
            act("copy", 0xF018F, p.folder ? "Copy folder" : "Copy file", "to paste elsewhere", ["clipboard"], () => {
                Clips.copy("printf '%s\\r\\n' " + quote(uriOf(p)) + " | wl-copy --type text/uri-list"); copied(p.folder ? "Folder" : "File")
            })
        ]
        // A folder has kitty among its apps already
        if (!p.folder) out.push(act("terminal", 0xF018D, "Terminal here", p.where, ["kitty", "shell", "console"], () => Sys.launch("kitty --directory " + quote(folder))))
        return out
    }
    // Each file manager has its own way to point at a file; the last is the common one
    function showCommand(p) {
        const files = usual({ mime: "inode/directory" })?.id ?? "", uri = Apps.quote(uriOf(p))
        if (/nautilus/i.test(files)) return "nautilus --select " + uri
        if (/nemo/i.test(files)) return "nemo " + Apps.quote(p.path)
        return "gdbus call --session --dest org.freedesktop.FileManager1 --object-path /org/freedesktop/FileManager1"
             + " --method org.freedesktop.FileManager1.ShowItems " + Apps.quote(JSON.stringify([uriOf(p)])) + " ''"
    }
    function uriOf(p) { return "file://" + p.path.split("/").map(encodeURIComponent).join("/") }

    // ---- opening ----
    // Exec lines have placeholders: %f %F for paths, %u %U for addresses. Others are dropped.
    function command(p, e) {
        const quote = Apps.quote
        if (e.id === "kitty") return "kitty --directory " + quote(p.folder ? p.path : p.path.replace(/\/[^\/]*$/, "") || "/")
        const uri = uriOf(p)
        let took = false
        let cmd = e.execString.replace(/%(.)/g, (all, c) => {
            if (c === "%") return "%"
            if (!"fFuU".includes(c)) return ""
            took = true
            return quote(c.toLowerCase() === "u" ? uri : p.path)
        })
        if (!took) cmd += " " + quote(p.path)
        if (e.runInTerminal) cmd = "kitty -e " + cmd
        return e.workingDirectory ? "cd " + quote(e.workingDirectory) + " && " + cmd : cmd
    }
    // e: the app or action, else the usual one. picked: chosen by hand, so remember it;
    // keep: use it for this type from now on.
    function open(p, e, picked, keep) {
        if (e?.action) { e.run(); return }
        const app = e ?? usual(p)
        if (!app) return
        const opened = Object.assign({}, saved.opened, { [p.path]: Math.round(Date.now() / 1000) })
        const old = Object.keys(opened).sort((a, b) => opened[b] - opened[a]).slice(100)
        for (const k of old) delete opened[k]
        saved.opened = opened
        if (picked) {
            const mine = Object.assign({}, saved.picks[p.mime])
            mine[app.id] = (mine[app.id] ?? 0) + 1
            saved.picks = Object.assign({}, saved.picks, { [p.mime]: mine })
        }
        if (keep) saved.usual = Object.assign({}, saved.usual, { [p.mime]: app.id })
        file.writeAdapter()
        Sys.launch(command(p, app))
    }
}
