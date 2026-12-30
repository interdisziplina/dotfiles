// The control centre. The line runs on from the terminus and down through the
// panel, with a stop for each section; the panel unrolls along with it.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Wayland

PanelWindow {
    id: win
    screen: Modes.screen ?? Quickshell.screens[0]
    visible: Modes.open || sheet.shown > 0
    anchors { top: true; right: true }
    exclusionMode: ExclusionMode.Ignore     // reaches up to the terminus
    implicitWidth: 400; implicitHeight: board.y + board.full + 8
    color: "transparent"
    WlrLayershell.namespace: "metro-centre"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Modes.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { y: board.y; width: win.width; height: Modes.open ? board.full : 0 }

    // The bar is part of it, so that a click on the terminus closes instead of reopening
    HyprlandFocusGrab {
        active: Modes.open
        windows: [win, Sys.bars[win.screen?.name]].filter(Boolean)
        onCleared: Modes.open = false
    }
    Binding { target: Modes; property: "bottom"; value: board.y + board.full - Theme.barHeight }

    // The line starts at the terminus (from), then moves over to trackX. Every section says
    // with stopY where its stop belongs; lineT is the place in the palette at height y.
    readonly property real trackX: 362
    readonly property real fromX: width - 23        // below the middle of the terminus
    readonly property real fromY: 39
    readonly property var stops: [switches, rails, timer, themes, power].map(s => board.y + s.y + s.stopY)
    readonly property real endY: stops[stops.length - 1]
    function lineT(y) { return 0.97 - 0.5 * Math.max(0, Math.min(1, (y - fromY) / (endY - fromY))) }

    Item {
        id: sheet                       // everything, revealed from the top
        property alias face: board
        property real shown: Modes.open ? 1 : 0
        Behavior on shown { NumberAnimation { duration: Modes.open ? 340 : 220; easing.type: Easing.OutCubic } }
        focus: true
        Keys.onEscapePressed: Modes.open = false
        y: win.fromY
        width: parent.width
        height: (board.y + board.full + 1 - y) * shown
        clip: true

        Item {
            y: -sheet.y
            width: parent.width; height: win.implicitHeight

            Rectangle {
                id: board
                readonly property real full: power.y + power.height + 16
                x: 4; y: Theme.barHeight + 12
                width: parent.width - 12
                // grows with the reveal, so its rounded lower edge is always there
                height: Math.max(0, Math.min(full, sheet.y + sheet.height - 1 - y))
                visible: height > 0
                radius: Math.min(20, height / 2)
                color: Theme.panel
                border { width: 1.5; color: Theme.ring }
            }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                readonly property var route: [Qt.point(win.fromX, win.fromY), Qt.point(win.fromX, board.y + 6),
                                              Qt.point(win.trackX, board.y + 6 + win.fromX - win.trackX), Qt.point(win.trackX, win.endY)]
                id: line
                ShapePath { strokeWidth: -1; fillColor: Theme.ink; PathPolyline { path: Theme.band(line.route, -5, 5) } }
                Ribbon { lane: 0; route: line.route; fromY: win.fromY; toY: win.endY; t0: 0.97; t1: 0.47 }
                Ribbon { lane: 1; route: line.route; fromY: win.fromY; toY: win.endY; t0: 0.97; t1: 0.47 }
                Ribbon { lane: 2; route: line.route; fromY: win.fromY; toY: win.endY; t0: 0.97; t1: 0.47 }
            }
            Repeater {
                model: win.stops
                Rectangle {
                    required property real modelData
                    x: win.trackX - 7; y: modelData - 7; width: 14; height: 14; radius: 7
                    color: Theme.stop; border { width: 2.5; color: Theme.ink }
                }
            }

            Item {
                id: content
                x: board.x + 14; y: board.y
                width: win.trackX - 18 - x
                height: board.full
                enabled: Modes.open

                // ---- the sections, from top to bottom ----
                Column {
                    id: switches
                    readonly property real stopY: height / 2
                    readonly property real pos: win.lineT(board.y + y + stopY)
                    y: 16; width: parent.width; spacing: 7
                    SwitchRow {
                        id: row1
                        width: parent.width
                        Switch {
                            id: wifi
                            mode: row1.modeOf(this); modeWidth: row1.widthOf(this); onHovered: row1.enter(this)
                            pos: switches.pos
                            glyph: Networking.wifiEnabled ? 0xF05A9 : 0xF05AA
                            label: "Wi-Fi"
                            detail: !Networking.wifiHardwareEnabled ? "Blocked by hardware switch" : !Networking.wifiEnabled ? "Off" : Sys.wifi ? Sys.wifi.name + " · " + Math.round(100 * Sys.wifi.signalStrength) + "%" : "Not connected"
                            on: Networking.wifiEnabled
                            usable: Networking.wifiHardwareEnabled
                            onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                            onMore: { Modes.open = false; Sys.launch("kitty nmtui") }
                        }
                        Switch {
                            id: bluetooth
                            mode: row1.modeOf(this); modeWidth: row1.widthOf(this); onHovered: row1.enter(this)
                            pos: switches.pos
                            glyph: on ? 0xF00AF : 0xF00B2
                            label: "Bluetooth"; detail: Sys.bluetoothInfo
                            on: Sys.bluetooth?.enabled ?? false
                            usable: Sys.bluetooth !== null
                            onToggled: Sys.bluetooth.enabled = !Sys.bluetooth.enabled
                            onMore: { Modes.open = false; Sys.launch("blueman-manager") }
                        }
                        Switch {
                            id: mic
                            mode: row1.modeOf(this); modeWidth: row1.widthOf(this); onHovered: row1.enter(this)
                            pos: switches.pos
                            glyph: on ? 0xF036C : 0xF036D
                            label: on ? "Mic on" : "Mic off"
                            detail: Sys.mic?.description ?? "No microphone"
                            on: Sys.mic !== null && !Sys.micMuted
                            usable: Sys.mic !== null
                            onToggled: Sys.toggleMic()
                        }
                    }
                    SwitchRow {
                        id: row2
                        width: parent.width
                        Switch {
                            id: quiet
                            mode: row2.modeOf(this); modeWidth: row2.widthOf(this); onHovered: row2.enter(this)
                            pos: switches.pos
                            glyph: on ? 0xF009B : 0xF009A
                            label: "Quiet"
                            detail: on ? "Messages go to the calendar" : "Messages are shown"
                            on: Notes.dnd
                            onToggled: Notes.dnd = !Notes.dnd
                        }
                        Switch {
                            id: awake
                            mode: row2.modeOf(this); modeWidth: row2.widthOf(this); onHovered: row2.enter(this)
                            pos: switches.pos
                            glyph: on ? 0xF0176 : 0xF06CA
                            label: "Awake"
                            detail: on ? (Modes.awakeForever ? "Awake " : "Awake · ") + Modes.awakeLeft : "Stay awake"
                            on: Modes.awake
                            onToggled: Modes.stayAwake(on ? 0 : 120)
                            choices: [
                                { t: "2 h", on: Modes.awake && !Modes.awakeForever, f: () => Modes.stayAwake(120) },
                                { t: "No limit", on: Modes.awakeForever, f: () => Modes.stayAwake(-1) },
                                { t: "+ Quiet", on: Modes.awake && Notes.dnd, f: () => {
                                    if (Modes.awake && Notes.dnd) { Notes.dnd = false; return }
                                    if (!Modes.awake) Modes.stayAwake(120)
                                    Notes.dnd = true
                                } }
                            ]
                        }
                        Switch {
                            id: night
                            mode: row2.modeOf(this); modeWidth: row2.widthOf(this); onHovered: row2.enter(this)
                            pos: switches.pos
                            glyph: 0xF0594
                            label: "Night"
                            detail: "Night light · " + Modes.warmth + " K"
                            on: Modes.night
                            onToggled: Modes.setNight(!Modes.night)
                            onScrolled: up => Modes.stepWarmth(up)
                            choices: [
                                { t: "Auto", on: Modes.nightAuto, f: () => Modes.setAuto(!Modes.nightAuto) },
                                { t: Modes.hhmm(Modes.nightFrom), on: false, f: () => Modes.shift("from", true), s: up => Modes.shift("from", up) },
                                { t: Modes.hhmm(Modes.nightTo), on: false, f: () => Modes.shift("to", true), s: up => Modes.shift("to", up) }
                            ]
                        }
                    }
                    Switch {            // always wide: it has the row to itself
                        id: record
                        mode: "wide"; modeWidth: parent.width
                        pos: switches.pos
                        glyph: 0xF044A
                        alert: Theme.red
                        label: "Record"
                        detail: on ? "Recording · " + Recorder.length + " · click to stop" : "Record the screen"
                        on: Recorder.active
                        onToggled: if (on) Recorder.stop(); else Recorder.start("screen")
                        choices: on ? [] : [
                            { t: "Screen", on: false, f: () => Recorder.start("screen") },
                            { t: "Area", on: false, f: () => Recorder.start("area") },
                            { t: "Window", on: false, f: () => Recorder.start("window") },
                            { t: "+ Sound", on: Recorder.sound === "system", f: () => { Recorder.sound = Recorder.sound === "system" ? "" : "system" } },
                            { t: "+ Mic", on: Recorder.sound === "mic", f: () => { Recorder.sound = Recorder.sound === "mic" ? "" : "mic" } }
                        ]
                    }
                    Switch {            // only with a second monitor
                        id: displays
                        visible: Displays.several
                        mode: "wide"; modeWidth: parent.width
                        pos: switches.pos
                        glyph: on ? 0xF037A : 0xF0379
                        label: "Screens"
                        detail: Sharing.active ? "Sharing workspace " + Sharing.ws + " · awake" : Displays.names
                        on: Displays.mode !== "extend" || Sharing.active
                        onToggled: if (on) Displays.choose("extend")
                        choices: [["Extend", "extend"], ["Mirror", "mirror"], ["Laptop", "laptop"], ["External", "external"]]
                            .map(c => ({ t: c[0], on: Displays.mode === c[1] && !Sharing.active, f: () => Displays.choose(c[1]) }))
                            // the workspace in view here; Extend ends it
                            .concat([{ t: "Share", on: Sharing.active, f: () => { Modes.open = false; Sharing.start(Sharing.current()) } }])
                    }
                }

                Column {
                    id: rails
                    readonly property real stopY: height / 2
                    readonly property real pos: win.lineT(board.y + y + stopY)
                    y: switches.y + switches.height + 14
                    width: parent.width; spacing: 4
                    Rail {
                        width: parent.width; pos: rails.pos
                        glyph: Sys.muted ? 0xF0581 : 0xF057E
                        dim: Sys.muted
                        value: Sys.volume / 100
                        text: Sys.muted ? "–" : Sys.volume
                        onMoved: to => Sys.setVolume(to)
                        onIconClicked: Sys.toggleMute()
                        onScrolled: up => Sys.stepVolume(up)
                    }
                    Rail {
                        width: parent.width; pos: rails.pos
                        glyph: 0xF00DF
                        value: Sys.brightness / 100
                        text: dragging ? Math.max(1, Math.round(100 * aim)) : Sys.brightness
                        onMoved: to => Sys.setBrightness(100 * to)
                        onScrolled: up => Sys.stepBrightness(up)
                    }
                }

                Rail {
                    id: timer
                    readonly property real stopY: 17
                    pos: win.lineT(board.y + y + stopY)
                    y: rails.y + rails.height + 14
                    width: parent.width
                    glyph: 0xF051B
                    // Evenly spaced, as on any metro map, whatever the real distances
                    readonly property var marks: [0, 5, 15, 25, 45, 60]
                    // Place on the rail (0..1) -> minutes, and back
                    function minutesAt(v) {
                        const k = Math.min(marks.length - 2, Math.floor(v * (marks.length - 1))), f = v * (marks.length - 1) - k
                        return Math.round(marks[k] + f * (marks[k + 1] - marks[k]))
                    }
                    function placeOf(m) {
                        const k = Math.max(1, marks.findIndex(x => x >= m))
                        return m >= 60 ? 1 : (k - 1 + (m - marks[k - 1]) / (marks[k] - marks[k - 1])) / (marks.length - 1)
                    }
                    readonly property int minutes: dragging ? minutesAt(aim) : Modes.timerMinutes
                    dim: minutes === 0
                    value: placeOf(Modes.timerMinutes)
                    text: minutes === 0 ? "off" : minutes + "′"
                    stops: marks.slice(1).map((m, i) => ({ at: (i + 1) / 5, t: String(m) }))
                    onReleased: to => Modes.setTimer(minutesAt(to))
                    onIconClicked: Modes.setTimer(0)
                }

                Row {                   // colour schemes
                    id: themes
                    readonly property real stopY: height / 2
                    y: timer.y + timer.height + 14
                    width: parent.width
                    spacing: (width - 46 * Theme.names.length) / (Theme.names.length - 1)
                    Repeater {
                        model: Theme.names
                        Rectangle {
                            id: swatch
                            required property string modelData
                            readonly property bool chosen: Theme.current === modelData
                            width: 46; height: 24; radius: 12
                            color: Theme.palettes[modelData].ink
                            border { width: chosen ? 2 : 1; color: chosen ? Theme.text : Theme.ring }
                            Row {
                                anchors.centerIn: parent
                                spacing: 2
                                Repeater {
                                    model: Theme.sample(swatch.modelData)
                                    Rectangle { required property color modelData; width: 7; height: 7; radius: 3.5; color: modelData }
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.set(swatch.modelData) }
                        }
                    }
                }

                Row {                   // the end of the line
                    id: power
                    readonly property real stopY: 18
                    y: themes.y + themes.height + 18
                    width: parent.width
                    Repeater {
                        model: [
                            { g: 0xF04B2, t: "Suspend", c: "systemctl suspend" },
                            { g: 0xF0717, t: "Hibernate", c: "systemctl hibernate" },
                            { g: 0xF0343, t: "Log out", c: "hyprctl dispatch 'hl.dsp.exit()'", ask: true },
                            { g: 0xF0709, t: "Reboot", c: "systemctl reboot", ask: true },
                            { g: 0xF0425, t: "Shut down", c: "systemctl poweroff", ask: true }
                        ]
                        Item {
                            id: exit
                            required property var modelData
                            width: power.width / 5; height: 54
                            // What closes every program takes a second click, and not a double one
                            property real asked: 0      // when the first came, 0 = not yet
                            readonly property bool sure: asked > 0
                            function press() {
                                if (modelData.ask && !sure) { asked = Date.now(); doubt.restart(); return }
                                if (modelData.ask && Date.now() - asked < 500) return
                                asked = 0
                                Modes.open = false
                                Sys.launch(modelData.c)
                            }
                            Timer { id: doubt; interval: 4000; onTriggered: exit.asked = 0 }
                            Connections { target: Modes; function onOpenChanged() { exit.asked = 0 } }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 36; height: 36; radius: 18
                                color: exit.sure ? Theme.amber : Theme.platform
                                Behavior on color { ColorAnimation { duration: 160 } }
                                border { width: 1.5; color: exitArea.containsMouse || exit.sure ? Theme.amber : Theme.ring }
                                Behavior on border.color { ColorAnimation { duration: 160 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: Theme.glyph(exit.modelData.g)
                                    color: exit.sure ? Theme.ink : exitArea.containsMouse ? Theme.amber : Theme.soft
                                    Behavior on color { ColorAnimation { duration: 160 } }
                                    font { family: Theme.glyphFont; pixelSize: 17 }
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 40
                                text: exit.sure ? "Really?" : exit.modelData.t
                                color: exit.sure ? Theme.amber : Theme.soft
                                font { family: Theme.font; pixelSize: 11; weight: Font.Medium }
                            }
                            MouseArea {
                                id: exitArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: exit.press()
                                onExited: exit.asked = 0
                            }
                        }
                    }
                }
            }
        }
    }
}
