pragma Singleton
// The state of the computer, and starting programs. Everything is event driven
// except cpu, memory and network counters (one slow timer, slower still on battery)
// and disk (every 5 minutes). Figures shown only on hover are gathered only then.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland

Singleton {
    id: root

    // Let Hyprland spawn programs, so they get its clean environment.
    function launch(cmd) {
        Hyprland.dispatch("hl.dsp.exec_cmd(" + JSON.stringify(cmd) + ")")
    }

    property string launching: ""       // the screen where the launcher is open
    property var bars: ({})             // screen name -> Bar, so that the launcher can join its track

    // Asking the app to activate itself only marks it urgent (Hyprland ignores
    // such requests by default), so tell Hyprland directly.
    function focusWindow(t) {
        if (t?.address) Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + t.address.replace(/^0x/, "") + '" })')
    }

    // Never the beamer while sharing, even if it has the focus for a moment
    function focusedScreen() { return Sharing.active ? Sharing.lap : Hyprland.focusedMonitor?.name ?? "" }

    // First of these names (icon, path, app id, app name) that leads to an icon
    function iconFor(names) {
        DesktopEntries.applications.values.length   // re-run once the app list has loaded
        for (const name of names) {
            if (!name) continue
            if (/^(file:|image:|\/)/.test(name)) return name.startsWith("/") ? "file://" + name : name
            for (const c of [name, DesktopEntries.heuristicLookup(name)?.icon, name.toLowerCase(), name.split(".").pop().toLowerCase()]) {
                const path = c ? Quickshell.iconPath(c, true) : ""
                if (path) return path
            }
        }
        return ""
    }

    // ---- is anybody looking? ----
    // After six minutes without a key or the mouse hypridle locks the screen, so nobody
    // sees the gauges: their timers rest, and start with a fresh reading on the first
    // movement. Not while staying awake, as then the bar remains in view.
    // They rest too while the bar is put away on every screen.
    readonly property bool inView: Quickshell.screens.some(s => bars[s.name]?.out ?? true)
    readonly property bool watched: inView && (Modes.awake || Sharing.active || !idle.isIdle)
    IdleMonitor { id: idle; timeout: 360; respectInhibitors: true }
    onWatchedChanged: if (watched) { lastTotal = 0; lastNet = null }     // no averages over the time away

    // ---- cpu / memory ----
    property int cpu: 0                 // percent, as all the figures without a unit
    property int mem: 0
    property real memTotalK: 0
    property real memUsedK: 0
    property real memFreeK: 0           // used, free and cached add up to the total
    property real memCachedK: 0         // files kept at hand, given back when needed
    property string hungry: ""          // the app using the most, looked up on hover only
    property real hungryK: 0
    property real lastIdle: 0           // the previous reading; load is the difference between two
    property real lastTotal: 0

    Timer {
        interval: UPower.onBattery ? 10000 : 4000
        running: root.watched; repeat: true; triggeredOnStart: true
        onTriggered: { statFile.reload(); memFile.reload(); if (root.detail !== "net" && root.rush === "") netFile.reload() }
    }
    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n", 1)[0].trim().split(/\s+/).slice(1, 9).map(Number)
            const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0)
            if (root.lastTotal > 0 && total > root.lastTotal)
                root.cpu = Math.round(100 * (1 - (idle - root.lastIdle) / (total - root.lastTotal)))
            root.lastIdle = idle; root.lastTotal = total
        }
    }
    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            const t = text()
            const total = Number(t.match(/MemTotal:\s+(\d+)/)[1])
            const avail = Number(t.match(/MemAvailable:\s+(\d+)/)[1])
            root.mem = Math.round(100 * (1 - avail / total))
            root.memTotalK = total; root.memUsedK = total - avail
            const free = Number(t.match(/MemFree:\s+(\d+)/)[1])
            root.memFreeK = free; root.memCachedK = Math.max(0, avail - free)
        }
    }

    // ---- disk ----
    property int disk: 0
    property real diskTotalK: 0         // K: in KiB, for gib()
    property real diskFreeK: 0
    Process {
        id: df
        command: ["df", "-k", "--output=pcent,size,avail", "/"]
        stdout: StdioCollector { onStreamFinished: {
            const f = text.split("\n")[1].trim().split(/\s+/)
            root.disk = parseInt(f[0]) || 0; root.diskTotalK = Number(f[1]); root.diskFreeK = Number(f[2])
        } }
    }
    Timer { interval: 300000; running: root.watched; repeat: true; triggeredOnStart: true; onTriggered: df.running = true }

    // ---- brightness (udev tells us when it changes) ----
    readonly property string backlight: "/sys/class/backlight/intel_backlight/"
    property int rawBrightness: 0
    property int maxBrightness: 1
    readonly property int brightness: Math.round(100 * rawBrightness / maxBrightness)
    FileView { path: root.backlight + "max_brightness"; onLoaded: root.maxBrightness = Number(text()) || 1 }
    FileView { id: brightFile; path: root.backlight + "brightness"; onLoaded: root.rawBrightness = Number(text()) }
    Process {
        running: true
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        stdout: SplitParser { onRead: brightFile.reload() }
    }
    function stepBrightness(up) {
        Quickshell.execDetached(["brightnessctl", "-q", "set", up ? "+5%" : "5%-", "-n", "1%"])
    }

    // While dragging: one brightnessctl at a time, always ending on the last value
    property int wantedBrightness: -1
    function setBrightness(percent) {
        wantedBrightness = Math.max(1, Math.min(100, Math.round(percent)))
        if (!brightSet.running) brightSet.start()
    }
    Process {
        id: brightSet
        function start() {
            command = ["brightnessctl", "-q", "set", root.wantedBrightness + "%"]
            root.wantedBrightness = -1
            running = true
        }
        onExited: if (root.wantedBrightness > 0) start()
    }

    // ---- audio ----
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int volume: Math.round(100 * (sink?.audio?.volume ?? 0))
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property bool micMuted: mic?.audio?.muted ?? false
    // Sound devices only tell their volume while something tracks them
    PwObjectTracker { objects: [root.sink, root.mic] }
    // setVolume: 0 to 1; the step functions: true for up
    function setVolume(v) { if (sink?.audio) sink.audio.volume = v }
    function toggleMic() { if (mic?.audio) mic.audio.muted = !mic.audio.muted }
    function stepVolume(up) {
        if (sink?.audio) sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + (up ? 0.05 : -0.05)))
    }
    function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted }

    // ---- network ----
    // The network connected to, not the device
    readonly property var wifi: {
        for (const d of Networking.devices.values)
            if (d.type === DeviceType.Wifi)
                for (const n of d.networks.values) if (n.connected) return n
        return null
    }
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property int signalPercent: wired ? 100 : Math.round(100 * (wifi?.signalStrength ?? 0))
    readonly property string netName: wired ? "Ethernet" : (wifi?.name ?? "Offline")
    readonly property bool online: wired || wifi !== null

    // ---- bluetooth ----
    readonly property var bluetooth: Bluetooth.defaultAdapter
    readonly property string bluetoothInfo: {
        if (!bluetooth) return "No adapter"
        if (!bluetooth.enabled) return "Off"
        const names = Bluetooth.devices.values.filter(d => d.connected).map(d => d.name + (d.batteryAvailable ? " " + Math.round(100 * d.battery) + "%" : ""))
        return names.length ? names.join(", ") : "Nothing connected"
    }

    // ---- battery ----
    readonly property var bat: UPower.displayDevice
    readonly property int battery: Math.round(100 * (bat?.percentage ?? 0))
    readonly property bool batteryKnown: (bat?.ready ?? false) && battery > 0
    readonly property bool plugged: !UPower.onBattery
    readonly property string batteryTime: {
        const s = plugged ? bat?.timeToFull : bat?.timeToEmpty
        if (!s) return plugged ? "plugged in" : "on battery"
        return duration(s) + (plugged ? " to full" : " left")
    }
    readonly property string batteryInfo: {
        const real = UPower.devices.values.find(d => d.isLaptopBattery)
        const parts = [Math.abs(bat?.changeRate ?? 0).toFixed(1) + " W"]
        if (real?.healthSupported) parts.push("health " + Math.round(real.healthPercentage) + "%")
        return parts.join(" · ")
    }

    // ---- media ----
    // The one playing, else any
    readonly property var player: {
        const all = Mpris.players.values.filter(p => !p.dbusName.endsWith(".playerctld"))   // it only mirrors the others
        return all.find(p => p.isPlaying) ?? all[0] ?? null
    }

    // ---- hover details: gathered only while `detail` names them ----
    property string detail: ""          // "net", "cpu", "mem", "disk" or "", set by GaugeRow
    property string uptime: ""
    property string load: ""
    property int temp: 0
    property string ip: ""
    property real rxRate: 0
    property real txRate: 0
    property var lastNet: null          // the previous reading: { t, rx, tx, dev }

    // How figures are written: 3h 20m, 1.5 (GiB), 12M (the gauge), 12.0 MB/s (the details)
    function duration(sec) {
        const d = Math.floor(sec / 86400), h = Math.floor(sec / 3600) % 24, m = Math.floor(sec / 60) % 60
        return d ? d + "d " + h + "h" : h ? h + "h " + m + "m" : m + "m"
    }
    function gib(k) { const g = k / 1048576; return g < 100 ? g.toFixed(1) : Math.round(g).toString() }
    function shortRate(b) { const m = b / 1e6; return m >= 1000 ? (m / 1000).toFixed(1) + "G" : m >= 10 ? Math.round(m) + "M" : m.toFixed(1) + "M" }
    function rate(b) { return b >= 1e6 ? (b / 1e6).toFixed(1) + " MB/s" : Math.round(b / 1e3) + " kB/s" }

    // The kernel's name of the device in use, as in /proc/net/dev
    readonly property string netDevice: {
        const d = Networking.devices.values.find(d => d.connected && d.type === (wired ? DeviceType.Wired : DeviceType.Wifi))
        return d?.name ?? ""
    }
    onDetailChanged: {
        if (detail === "net") { if (rush === "") { lastNet = null; rxRate = 0; txRate = 0 } ipProc.running = true }
        if (detail === "mem") { memFile.reload(); hungryProc.running = true }
        if (detail === "disk") df.running = true
    }
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: root.watched && (root.detail === "cpu" || root.detail === "net")
        onTriggered: {
            if (root.detail === "net") netFile.reload()
            else { uptimeFile.reload(); loadFile.reload(); if (tempFile.path != "") tempFile.reload() }
        }
    }
    // ---- rush hour: a big download or upload, shown in place of the signal ----
    // It has to last a few seconds, as videos load in short bursts, and it stays a
    // little after it is over. Read along with cpu and memory, more often only meanwhile.
    readonly property real rushDown: 5e6        // bytes per second
    readonly property real rushUp: 2e6
    property string rush: ""            // "", "down" or "up"
    property real rushSince: 0
    property real rushLast: 0
    property real rushTop: 1            // the fastest this time, fills the gauge
    readonly property real rushRate: rush === "up" ? txRate : rxRate
    // Called after every reading, with the times of this one and the one before, or
    // with zeros if there is no connection. Speeds count relative to their thresholds;
    // once shown, half of that is enough to stay.
    function watchRush(now, before) {
        const down = rxRate / rushDown, up = txRate / rushUp, most = Math.max(down, up)
        if (now > 0 && most >= (rush === "" ? 1 : 0.5)) {
            if (rushSince === 0) rushSince = before
            rushLast = now
            if (now - rushSince >= 6000) {
                const way = up > down ? "up" : "down"
                if (rush !== way) { rushTop = 1; rush = way }
                rushTop = Math.max(rushTop, rushRate)
            }
        } else {
            rushSince = 0
            if (rush !== "" && Date.now() - rushLast > 8000) rush = ""
        }
    }
    Timer {
        interval: 2000; repeat: true
        running: root.rush !== "" && root.detail !== "net" && root.watched
        onTriggered: netFile.reload()
    }
    FileView {
        id: netFile
        path: "/proc/net/dev"
        onLoaded: {
            const row = text().split("\n").find(l => l.trim().startsWith(root.netDevice + ":"))
            if (!row) { root.lastNet = null; root.watchRush(0, 0); return }
            const f = row.split(":")[1].trim().split(/\s+/).map(Number)
            const now = { t: Date.now(), rx: f[0], tx: f[8], dev: root.netDevice }
            const old = root.lastNet?.dev === now.dev ? root.lastNet : null
            // Two readings right after each other would give wild speeds
            if (old && now.t - old.t > 200) {
                root.rxRate = 1000 * (now.rx - old.rx) / (now.t - old.t)
                root.txRate = 1000 * (now.tx - old.tx) / (now.t - old.t)
                root.watchRush(now.t, old.t)
            }
            if (!old || now.t - old.t > 200) root.lastNet = now
        }
    }
    FileView { id: uptimeFile; path: "/proc/uptime"; onLoaded: root.uptime = root.duration(parseFloat(text())) }
    FileView { id: loadFile; path: "/proc/loadavg"; onLoaded: root.load = text().split(" ")[0] }
    FileView { id: tempFile; onLoaded: root.temp = Math.round(Number(text()) / 1000) }
    Process {                           // zone numbers can change between boots
        running: true
        command: ["sh", "-c", "for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat $z/type)\" = x86_pkg_temp ] && echo $z/temp && break; done"]
        stdout: StdioCollector { onStreamFinished: tempFile.path = text.trim() }
    }
    Process {
        id: hungryProc
        command: [Quickshell.shellDir + "/hungry.py"]
        stdout: StdioCollector { onStreamFinished: {
            const f = text.trim().split("\t")
            if (f.length !== 2) return
            root.hungry = DesktopEntries.heuristicLookup(f[0])?.name ?? f[0]
            root.hungryK = Number(f[1])
        } }
    }
    Process {
        id: ipProc
        command: ["ip", "-4", "-o", "addr", "show", "dev", root.netDevice]
        stdout: StdioCollector { onStreamFinished: root.ip = text.match(/inet ([\d.]+)/)?.[1] ?? "" }
    }
}
