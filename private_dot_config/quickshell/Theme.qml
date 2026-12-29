pragma Singleton
// Colours and measurements. The palette is chosen in settings.json, from the
// control centre, or with:  qs ipc call theme set moss   /   qs ipc call theme next
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // line: outer, middle and core stripe of the track (also used by the gauges)
    // train: gradient ends; ring: station outline; faint: the time
    // ink: outlines and the dark behind; platform: raised surfaces; text, soft: main and
    // secondary text; onTrain: text on the train
    // Optional: spectrum (a function below) colours everything by its position
    // along the bar; lanes: true runs the stripes side by side, not nested;
    // amber/red: warning colours.
    readonly property var palettes: ({
        cubehelix: { ink: "#121216", platform: "#212127", ring: "#50505c", text: "#d4d4da", soft: "#9292a0", faint: "#5e5e6a",
                    spectrum: helix },
        rainbow:  { ink: "#131317", platform: "#24242b", ring: "#4d4d5a", text: "#dcdce2", soft: "#9696a4", faint: "#5f5f6c",
                    spectrum: rainbow },
        rgb:      { ink: "#000000", platform: "#1c1c1c", ring: "#5a5a5a", text: "#ffffff", soft: "#a0a0a0", faint: "#606060",
                    line: ["#ff0000", "#00ff00", "#0000ff"], train: ["#ff0000", "#0000ff"], onTrain: "#ffffff", lanes: true,
                    amber: "#ffff00", red: "#ff00ff" },
        pride:    { ink: "#10121c", platform: "#2a2e42", ring: "#ffffff", text: "#ffffff", soft: "#9aa0b8", faint: "#626883",
                    line: ["#5bcefa", "#f5a9b8", "#ffffff"], train: ["#5bcefa", "#f5a9b8"], onTrain: "#10121c" },
        moss:     { ink: "#151a17", platform: "#212823", ring: "#465349", text: "#c6cec7", soft: "#88958b", faint: "#56625a",
                    line: ["#465f50", "#6b7355", "#90967f"], train: ["#3a5244", "#525a42"], onTrain: "#e3e9e3" },
        ember:    { ink: "#1b1715", platform: "#2a2420", ring: "#584c44", text: "#d3cac3", soft: "#9b8e85", faint: "#665b53",
                    line: ["#6b4f43", "#80684c", "#9c8f80"], train: ["#5c443a", "#665340"], onTrain: "#efe8e2" }
    })

    // Cubehelix (D. A. Green, 2011): a helix around the black-white diagonal of
    // the RGB cube. The offset from the diagonal lies in a plane of constant
    // perceived brightness, so 0.30 R + 0.59 G + 0.11 B equals l exactly:
    // the hue spirals while brightness climbs in a straight line.
    function helix(t) {
        const l = 0.30 + 0.56 * t
        const phi = 2 * Math.PI * (0.5 / 3 - 1.5 * l), a = l * (1 - l) / 2
        const c = Math.cos(phi), s = Math.sin(phi)
        return Qt.rgba(clamp(l + a * (-0.14861 * c + 1.78277 * s)),
                       clamp(l + a * (-0.29227 * c - 0.90649 * s)),
                       clamp(l + a * (1.97294 * c)), 1)
    }
    // Hue circle in Oklch, so yellow does not glare and blue does not sink.
    function rainbow(t) {
        const h = (25 + 305 * t) * Math.PI / 180, A = 0.15 * Math.cos(h), B = 0.15 * Math.sin(h), L = 0.74
        const l = Math.pow(L + 0.3963377774 * A + 0.2158037573 * B, 3)
        const m = Math.pow(L - 0.1055613458 * A - 0.0638541728 * B, 3)
        const s = Math.pow(L - 0.0894841775 * A - 1.2914855480 * B, 3)
        const g = x => { x = clamp(x); return x <= 0.0031308 ? 12.92 * x : 1.055 * Math.pow(x, 1 / 2.4) - 0.055 }
        return Qt.rgba(g(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
                       g(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
                       g(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s), 1)
    }
    function clamp(x) { return Math.max(0, Math.min(1, x)) }

    // Colour at position t (0 left, 1 right); plain palettes use the fallback.
    function tint(t, fallback) { return p.spectrum ? p.spectrum(clamp(t)) : fallback }
    // Text colour readable on a train at position t
    function onTrainAt(t) {
        if (!p.spectrum) return p.onTrain
        const c = p.spectrum(clamp(t))
        return 0.30 * c.r + 0.59 * c.g + 0.11 * c.b > 0.48 ? ink : "#ffffff"
    }
    // Colour of one stripe (0 outer, 1 middle, 2 core) at position t
    function stripe(t, lane) {
        if (!p.spectrum) return p.line[lane]
        const c = p.spectrum(clamp(t))
        return lane === 0 ? Qt.darker(c, 1.7) : c
    }
    // From where to where each stripe runs, sideways from the middle of the line
    readonly property var lanes: p.lanes ? [[-3.75, -1.25], [-1.25, 1.25], [1.25, 3.75]]
                                         : [[-3.75, 3.75], [-2.25, 2.25], [-0.75, 0.75]]
    // Outline of the band between two sideways offsets from route r (mitred
    // corners). Strokes cannot carry a gradient, filled outlines can.
    function band(r, from, to) {
        const n = r.length, one = [], two = []
        const normal = (a, b) => { const l = Math.hypot(b.x - a.x, b.y - a.y) || 1; return { x: -(b.y - a.y) / l, y: (b.x - a.x) / l } }
        for (let i = 0; i < n; i++) {
            const u = normal(r[Math.max(0, i - 1)], r[Math.max(1, i)])
            const v = normal(r[Math.min(n - 2, i)], r[Math.min(n - 1, i + 1)])
            const k = 1 / Math.max(0.3, 1 + u.x * v.x + u.y * v.y)
            const mx = (u.x + v.x) * k, my = (u.y + v.y) * k
            one.push(Qt.point(r[i].x + from * mx, r[i].y + from * my))
            two.push(Qt.point(r[i].x + to * mx, r[i].y + to * my))
        }
        return one.concat(two.reverse(), [one[0]])
    }
    // A few colours to tell a palette by, for the control centre
    function sample(name) {
        const q = palettes[name]
        return q.spectrum ? [0.05, 0.3, 0.55, 0.8].map(q.spectrum) : q.line
    }
    readonly property var names: Object.keys(palettes)
    readonly property string current: palettes[settings.palette] ? settings.palette : "cubehelix"
    readonly property var p: palettes[current]

    readonly property color ink: p.ink
    readonly property color panel: Qt.alpha(ink, 0.93)
    readonly property color platform: p.platform
    readonly property color ring: p.ring
    readonly property color text: p.text
    readonly property color soft: p.soft
    readonly property color faint: p.faint
    readonly property color lineA: p.line?.[0] ?? p.soft
    readonly property color lineB: p.line?.[1] ?? p.soft
    readonly property color lineC: p.line?.[2] ?? p.soft
    readonly property color stop: p.lanes ? "#ffffff" : lineC   // station dots
    readonly property color trainA: p.train?.[0] ?? p.soft
    readonly property color trainB: p.train?.[1] ?? p.soft
    readonly property color amber: p.amber ?? "#d9a05b"
    readonly property color red: p.red ?? "#e0525f"

    readonly property int barHeight: 48
    readonly property int tunnelY: 8     // track height between the islands
    readonly property int stationY: 24   // track height through the workspaces
    readonly property int lowY: 39       // track height under title and gauges

    readonly property string font: "Inter Display"
    readonly property string glyphFont: "IosevkaTerm Nerd Font"
    // Symbols are written as code points, as editors tend to show the real ones as boxes
    function glyph(code) { return String.fromCodePoint(code) }

    function set(name) {
        if (!palettes[name]) return false
        settings.palette = name
        file.writeAdapter()
        return true
    }
    FileView {
        id: file
        path: Quickshell.shellDir + "/settings.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter { id: settings; property string palette: "cubehelix" }
    }
    // ---- lock screen ----
    // hyprlock reads its colours from this file (see ~/.config/hypr/hyprlock.conf).
    // It lies in the state folder, so changing themes does not touch the dotfiles.
    readonly property string lockColours: {
        const hex = c => Array.from([c.r, c.g, c.b, c.a], v => Math.round(255 * v).toString(16).padStart(2, "0")).join("")
        const rgba = (c, a) => "rgba(" + hex(Qt.alpha(c, a ?? 1)) + ")"
        const stripe = lane => p.spectrum ? [0, 1, 2, 3, 4, 5, 6, 7, 8].map(i => rgba(stripeColor(i / 8, lane))).join(" ") + " 0deg"
                                          : rgba(stripeColor(0, lane))
        const y = p.lanes ? [7, 0, -7] : [0, 0, 0], b = p.lanes ? [3, 3, 3] : [9, 5, 1]
        const lines = ["# Written by the bar (Theme.qml) whenever the theme changes",
            "$ink = " + rgba(ink), "$casing = " + rgba(ink, 0.85), "$text = " + rgba(text), "$soft = " + rgba(text, 0.65),
            "$stop = " + rgba(stop), "$amber = " + rgba(amber), "$red = " + rgba(red)]
        for (const i of [0, 1, 2]) lines.push("$stripe" + i + " = " + stripe(i), "$y" + i + " = " + y[i], "$b" + i + " = " + b[i])
        lines.push("$redText = ##" + hex(red).slice(0, 6))      // for text markup; ## is an escaped #
        const train = p.spectrum ? p.spectrum(0.5) : stop
        lines.push("$train = " + rgba(train), "$trainText = ##" + hex(train).slice(0, 6))
        return lines.join("\n") + "\n"
    }
    function stripeColor(t, lane) { const c = stripe(t, lane); return typeof c === "string" ? Qt.color(c) : c }
    onLockColoursChanged: lockFile.setText(lockColours)
    Component.onCompleted: lockFile.setText(lockColours)
    FileView {
        id: lockFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/metro-lock.conf"
        preload: false
        printErrors: false
    }

    IpcHandler {
        target: "theme"
        function set(name: string): string { return root.set(name) ? name : "unknown, try: " + root.names.join(" ") }
        function next(): string {
            const n = root.names[(root.names.indexOf(root.current) + 1) % root.names.length]
            root.set(n); return n
        }
        function list(): string { return root.names.join(" ") }
    }
}
