// The departure board. Drops from the bar; type a destination, the train
// waits at the best match.
//   Enter, click  start       with Shift or Ctrl  go to the open window instead
//   arrows, Tab, Ctrl+J/K/N/P  move      Esc  close      Ctrl+U  clear
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: win
    property bool open: false
    property int selected: 0
    readonly property int maxRows: 8
    readonly property int rowHeight: 42
    readonly property int firstRow: 66
    readonly property int trackX: 30
    readonly property var results: open || visible ? Apps.search(input.text, maxRows) : []

    visible: open || board.shown > 0
    anchors { top: true }
    exclusionMode: ExclusionMode.Ignore     // reaches up over the bar, to join its track
    implicitWidth: 520; implicitHeight: Theme.barHeight + firstRow + maxRows * rowHeight + 24
    color: "transparent"
    WlrLayershell.namespace: "metro-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { y: Theme.barHeight; width: win.width; height: win.open ? board.y + board.height - y : 0 }

    // ---- the junction with the bar's track ----
    readonly property var bar: Sys.bars[screen?.name] ?? null
    readonly property real barX: bar ? (bar.width - width) / 2 + trackX : 0     // our line, seen from the bar
    readonly property real t0: bar ? barX / bar.width : 0.3                     // the bar's colour there
    readonly property real fullEnd: firstRow + (maxRows - 0.5) * rowHeight
    function lineT(y) { return t0 + (0.97 - t0) * Math.max(0, Math.min(1, y / fullEnd)) }   // colour further down

    function toggle() {
        if (open) { open = false; return }
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        input.text = ""; selected = 0; target = null
        open = true
        input.forceActiveFocus()
    }
    function move(d) { if (results.length) selected = (selected + d + results.length) % results.length }
    function accept(jump) {
        const e = results[selected]
        if (!e) return
        const w = jump ? Apps.windowOf(e) : null
        if (w) target = w; else Apps.start(e)
        open = false
    }
    // Jump once the launcher is gone; until then it holds the keyboard focus.
    property var target: null
    onVisibleChanged: if (!visible && target) { Sys.focusWindow(target); target = null }

    IpcHandler { target: "launcher"; function toggle(): void { win.toggle() } }
    HyprlandFocusGrab { active: win.open; windows: [win]; onCleared: win.open = false }

    Item {
        id: board
        property real shown: win.open ? 1 : 0
        Behavior on shown { NumberAnimation { duration: win.open ? 190 : 130; easing.type: Easing.OutCubic } }
        width: parent.width
        height: win.firstRow + Math.max(1, win.results.length) * win.rowHeight + 10
        Behavior on height { enabled: win.open; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
        y: Theme.barHeight + 12 - 26 * (1 - shown)
        opacity: shown

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: Theme.panel
            border { width: 1.5; color: Theme.ring }
        }

        // The line branches off the bar's track like a set of points, in the same
        // stripes and colour, and runs on to the last stop.
        Shape {
            id: branch
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            readonly property real joinX: win.trackX - 14
            readonly property real joinY: (win.bar ? win.bar.trackYAt(win.barX - 14) : Theme.tunnelY) - board.y
            readonly property real leadY: (win.bar ? win.bar.trackYAt(win.barX - 18) : Theme.tunnelY) - board.y  // same slope as the track
            readonly property real end: win.results.length ? board.height - 10 - win.rowHeight / 2 : 33
            readonly property var route: [Qt.point(joinX - 4, leadY), Qt.point(joinX, joinY),
                                          Qt.point(win.trackX, joinY + 14), Qt.point(win.trackX, end)]
            ShapePath {
                strokeWidth: -1; fillColor: Theme.ink
                PathPolyline { path: Theme.band(branch.route.slice(1), -5, 5) }
            }
            Ribbon { lane: 0; route: branch.route; toY: win.fullEnd; t0: win.t0; t1: 0.97 }
            Ribbon { lane: 1; route: branch.route; toY: win.fullEnd; t0: win.t0; t1: 0.97 }
            Ribbon { lane: 2; route: branch.route; toY: win.fullEnd; t0: win.t0; t1: 0.97 }
        }

        // ---- where to? ----
        Rectangle {
            x: win.trackX - 10; y: 23; width: 20; height: 20; radius: 10
            color: Theme.ink
            border { width: 3; color: Theme.stop }
        }
        TextInput {
            id: input
            x: 58; y: 16; width: parent.width - 80; height: 34
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            focus: true
            color: Theme.text
            selectionColor: Theme.tint(0.3, Theme.trainA); selectedTextColor: Theme.onTrainAt(0.3)
            font { family: Theme.font; pixelSize: 20; weight: Font.Medium }
            onTextChanged: win.selected = 0
            cursorDelegate: Rectangle {     // steady: a blinking one would keep redrawing
                width: 2; radius: 1
                color: Theme.tint(0.1, Theme.lineB)
                visible: win.open
            }
            Keys.onPressed: ev => {
                const ctrl = ev.modifiers & Qt.ControlModifier, k = ev.key
                ev.accepted = true
                if (k === Qt.Key_Escape) win.open = false
                else if (k === Qt.Key_Return || k === Qt.Key_Enter) win.accept(ctrl || (ev.modifiers & Qt.ShiftModifier))
                else if (k === Qt.Key_Down || k === Qt.Key_Tab || (ctrl && (k === Qt.Key_J || k === Qt.Key_N))) win.move(1)
                else if (k === Qt.Key_Up || k === Qt.Key_Backtab || (ctrl && (k === Qt.Key_K || k === Qt.Key_P))) win.move(-1)
                else if (ctrl && k === Qt.Key_U) input.text = ""
                else ev.accepted = false
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Where to?"
                color: Theme.faint
                font: input.font
            }
        }
        Rectangle { x: 58; y: 56; width: parent.width - 80; height: 1; color: Theme.platform }

        // ---- the train ----
        Rectangle {
            id: train
            readonly property real t: win.lineT(y + height / 2)
            visible: win.results.length > 0
            x: win.trackX - 14; width: parent.width - x - 14
            y: win.firstRow + win.selected * win.rowHeight + 2; height: win.rowHeight - 4
            Behavior on y { enabled: win.open; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            radius: height / 2
            border { width: 1.5; color: Theme.lineC }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.tint(train.t, Theme.trainA) }
                GradientStop { position: 1; color: Theme.tint(train.t + 0.1, Theme.trainB) }
            }
        }

        // ---- the stops ----
        Repeater {
            model: win.maxRows
            Item {
                id: stop
                required property int index
                readonly property var entry: win.results[index] ?? null
                readonly property bool here: win.selected === index
                readonly property var window: entry ? Apps.windowOf(entry) : null
                readonly property color fg: here ? Theme.onTrainAt(train.t) : Theme.text
                visible: entry !== null
                y: win.firstRow + index * win.rowHeight
                width: board.width; height: win.rowHeight

                Rectangle {
                    x: win.trackX - 5; anchors.verticalCenter: parent.verticalCenter
                    width: 10; height: 10; radius: 5
                    color: Theme.stop
                    border { width: 2; color: Theme.ink }
                }
                IconImage {
                    id: icon
                    x: 54; anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 24
                    source: stop.entry ? Sys.iconFor([stop.entry.icon, stop.entry.id]) : ""
                    asynchronous: true
                }
                Text {
                    id: name
                    x: 90; anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 250); elide: Text.ElideRight
                    text: stop.entry?.name ?? ""; textFormat: Text.PlainText
                    color: stop.fg
                    font { family: Theme.font; pixelSize: 15; weight: stop.here ? Font.DemiBold : Font.Medium }
                }
                Text {
                    x: name.x + name.width + 10; anchors.baseline: name.baseline
                    width: Math.max(0, (platform.visible ? platform.x : stop.width - 26) - x - 10); elide: Text.ElideRight
                    text: { const g = stop.entry?.genericName ?? ""; return g === stop.entry?.name ? "" : g }
                    textFormat: Text.PlainText
                    color: stop.here ? stop.fg : Theme.soft; opacity: stop.here ? 0.75 : 1
                    font { family: Theme.font; pixelSize: 12 }
                }
                Rectangle {             // already open: on which workspace
                    id: platform
                    visible: stop.window !== null
                    anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                    width: Math.max(24, label.implicitWidth + 14); height: 22; radius: 11
                    color: stop.here ? "transparent" : Theme.platform
                    border { width: 1.5; color: stop.here ? stop.fg : Theme.ring }
                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: (stop.window?.workspace?.id ?? 0) > 0 ? stop.window.workspace.id : "•"
                        color: stop.here ? stop.fg : Theme.soft
                        font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onPositionChanged: win.selected = stop.index    // only real movement, not the list appearing under the pointer
                    onClicked: m => { win.selected = stop.index; win.accept(m.button === Qt.MiddleButton || (m.modifiers & (Qt.ShiftModifier | Qt.ControlModifier))) }
                }
            }
        }
        Text {
            visible: win.results.length === 0
            x: 58; y: win.firstRow + 10
            text: "No service to this destination"
            color: Theme.soft
            font { family: Theme.font; pixelSize: 14 }
        }
    }
}
