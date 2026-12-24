pragma Singleton
// Screen recording with wf-recorder, encoded by the Intel GPU. Files go to
// ~/Videos/Recordings. Nothing runs or ticks unless something is being recorded.
//   qs ipc call recorder stop
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string sound: ""           // "" none, "system" or "mic"
    readonly property bool active: rec.running
    property bool stopping: false
    property real began: 0
    property string file: ""
    property string problem: ""
    property string region: ""          // from slurp; empty for the whole screen
    property string output: ""

    SystemClock { id: clock; enabled: root.active; precision: SystemClock.Minutes }
    readonly property string length: { clock.date; return active ? Math.floor((Date.now() - began) / 60000) + " min" : "" }

    // The panel folds away first, so that it is not in the picture.
    function start(area) {
        if (active || wait.running || slurp.running) return
        output = (Modes.screen ?? Quickshell.screens[0]).name
        wait.area = area
        Modes.open = false
        wait.restart()
    }
    function stop() {
        if (!active || stopping) return
        stopping = true
        rec.signal(2)                   // SIGINT: finish the file properly
    }
    Timer {
        id: wait
        property bool area: false
        interval: 400
        onTriggered: if (area) slurp.running = true; else { root.region = ""; root.begin() }
    }
    Process {                           // Esc cancels: nothing happens
        id: slurp
        command: ["slurp"]
        stdout: StdioCollector { id: picked }
        onExited: code => { if (code === 0 && picked.text.trim()) { root.region = picked.text.trim(); root.begin() } }
    }
    function begin() {
        const dir = (Quickshell.env("XDG_VIDEOS_DIR") || Quickshell.env("HOME") + "/Videos") + "/Recordings"
        file = dir + "/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4"
        const device = sound === "system" ? (Sys.sink?.name ?? "") + ".monitor" : sound === "mic" ? Sys.mic?.name ?? "" : ""
        const args = ["-f", file]
            .concat(region ? ["-g", region] : ["-o", output], sound ? ["--audio=" + device] : [])
        problem = ""; stopping = false; began = Date.now()
        // -D: by default it captures only when something moves, and then also notices
        // "stop" only at the next movement. The Intel GPU's node can change between
        // boots, and its stable name has colons, which ffmpeg cannot digest.
        // setpriv: if the bar dies, the recording is finished, not left running
        rec.command = ["sh", "-c", 'mkdir -p "$1" && shift && exec setpriv --pdeathsig INT wf-recorder -D -r 30 -c h264_vaapi -d "$(readlink -f /dev/dri/by-path/pci-0000:00:02.0-render)" "$@"', "sh", dir].concat(args)
        rec.running = true
    }
    Process {
        id: rec
        stderr: SplitParser { onRead: line => { if (line.trim()) root.problem = line.trim() } }
        onExited: code => {
            const path = root.file, ok = code === 0
            root.stopping = false
            Notes.post({
                app: "Recording", glyph: Theme.glyph(0xF044A), total: ok ? 8 : 0,
                summary: ok ? "Recording saved" : "Recording failed",
                body: ok ? "Click to show it in the folder" : root.problem.replace(/[<>&]/g, " "),
                run: ok ? () => Sys.launch("nemo '" + path.replace(/'/g, "'\\''") + "'") : null
            })
        }
    }
    IpcHandler { target: "recorder"; function stop(): void { root.stop() } }
}
