// The departure board. Drops from the bar; type a destination, the train
// waits at the best match.
//   Enter, click  start       with Shift or Ctrl  go to the open window instead
//   arrows, Tab, Ctrl+J/K/N/P  move      Esc  close      Ctrl+U  clear
// ' lists what was copied (see Clips.qml):
//   Enter  copy it again       Delete  forget it
// Sums and conversions are answered in the first stop (see Calc.qml):
//   Enter  copy the answer       Right  carry on with it
// Recently used files and folders are destinations too; "/" lists only them.
//   Enter, click  open       Right, Ctrl+Enter, right click  change: pick the app
//   when changing: type to find any app      Ctrl+Enter  use it for this kind from now on
//                  the last stops are not apps: show in folder, copy, terminal
//                  Esc, Left, Backspace  back
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: win
    property bool open: false
    readonly property int selected: list.selected
    readonly property int maxRows: 8
    readonly property int lineRows: 10      // when changing: apps, then what else to do
    readonly property int rowHeight: 42
    readonly property int firstRow: 66
    readonly property int trackX: 30
    // Two lists: main has the destinations, lines the apps to open one with. The text typed
    // for each is kept, so that going back finds everything as it was.
    readonly property Stops list: changing ? lines : main
    readonly property var results: list.results
    readonly property var found: open || visible ? Apps.destinations(mainText, maxRows) : []
    readonly property var apps: ticket && (open || visible) ? Places.appsFor(ticket, lineText, lineRows) : []

    // ---- changing: which app to open a file or folder with ----
    property bool changing: false
    property var ticket: null           // the file or folder; stays until the next one, for the way back
    property string greeting: ""        // in the empty field, from Lines.qml
    property string hint: ""            // the same while changing
    property string mainText: ""
    property string lineText: ""
    property real leg: changing ? 1 : 0 // 0 main list, 1 the apps, in between while sliding
    Behavior on leg { enabled: win.open; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    function change() {
        const p = main.results[main.selected]
        if (changing || !p?.place) return
        hint = Lines.pick("change")
        ticket = p; lineText = ""; lines.selected = 0
        changing = true
        input.text = ""
    }
    function back() {
        const at = main.selected
        changing = false
        input.text = mainText
        main.selected = at
    }

    visible: open || board.shown > 0
    anchors { top: true }
    exclusionMode: ExclusionMode.Ignore     // reaches up over the bar, to join its track
    implicitWidth: 520; implicitHeight: Theme.barHeight + firstRow + lineRows * rowHeight + 24
    color: "transparent"
    WlrLayershell.namespace: "metro-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { y: Theme.barHeight; width: win.width; height: win.open ? board.y + board.height - y : 0 }

    // ---- the junction with the bar's track ----
    readonly property var bar: Sys.bars[screen?.name] ?? null
    readonly property real barX: bar ? (bar.width - width) / 2 + trackX : 0     // our line, seen from the bar
    readonly property real t0: bar ? barX / bar.width : 0.3                     // the bar's colour there
    readonly property real fullEnd: firstRow + (lineRows - 0.5) * rowHeight
    function lineT(y) { return t0 + (0.97 - t0) * Math.max(0, Math.min(1, y / fullEnd)) }   // colour further down

    Binding { target: Sys; property: "launching"; value: win.open ? win.screen?.name ?? "" : "" }
    function toggle() {
        if (open) { open = false; return }
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        changing = false; ticket = null; mainText = ""; lineText = ""
        input.text = ""; main.selected = 0; target = null
        Places.refresh()
        Calc.carried = ""; Calc.dated = false
        greeting = Lines.pick("where")
        Modes.open = false
        tries = 0; pointer = null
        open = true
        input.forceActiveFocus()
    }
    Binding { target: Clips; property: "shown"; value: (win.open || win.visible) && win.mainText.startsWith("'") }
    // d: 1 down, -1 up; round and round
    function move(d) {
        const next = results[selected + d]
        if (results[selected]?.clip && !next?.clip && Clips.scroll(d)) return   // the list moves, the train stays
        if (results.length) list.selected = (selected + d + results.length) % results.length
        if (results[selected]?.id !== "clear") Clips.sure = false
    }
    // jump: with Shift or Ctrl. Then an app's window is focused, a file asks for the app,
    // and an app picked for a file becomes the usual one.
    function accept(jump) {
        const e = results[selected]
        if (!e) return
        if (changing) { Places.open(ticket, e, true, jump); open = false; return }
        if (e.action) { const stay = e.stay; e.run(); if (!stay) open = false; return }
        if (e.place) {
            if (jump) { change(); return }
            Places.open(e); open = false; return
        }
        const w = jump ? Apps.windowOf(e) : null
        if (w) target = w; else Apps.start(e)
        open = false
    }
    // Jump once the launcher is gone; until then it holds the keyboard focus.
    property var target: null           // the window
    property var pointer: null          // where the mouse was last seen
    onVisibleChanged: if (!visible && target) { Sys.focusWindow(target); target = null }

    IpcHandler { target: "launcher"; function toggle(): void { win.toggle() } }

    // ---- open means typing goes here ----
    // A click elsewhere closes the launcher. Whatever else takes the keyboard (say,
    // the control centre on its way out) has to give it back, or the launcher closes.
    property bool armed: true           // false for a moment, to grab again
    property real armedAt: 0            // when the grab last began
    property int tries: 0               // to get the keyboard back, in a row
    property real centreLeft: 0         // when the control centre last closed
    HyprlandFocusGrab {
        active: win.open && win.armed
        windows: [win]
        onActiveChanged: if (active) win.armedAt = Date.now()
        onCleared: {
            // Not a click: just after the start it is about the grab before this one,
            // and the control centre ends every grab when its surface goes.
            if (Date.now() - win.armedAt < 200 || Date.now() - win.centreLeft < 900) win.retake()
            else win.open = false
        }
    }
    function retake() {
        if (!open || rearm.running) return
        if (++tries > 4) { open = false; return }
        armed = false
        rearm.start()
    }
    Timer { id: rearm; interval: 40; onTriggered: win.armed = true }
    Timer {
        running: win.open && !input.activeFocus
        interval: 150; repeat: true
        onTriggered: win.retake()
    }
    Connections { target: Modes; function onOpenChanged() { if (Modes.open) win.open = false; else win.centreLeft = Date.now() } }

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
            x: 58 + (tag.width + 10) * win.leg; y: 16; width: parent.width - 22 - x; height: 34
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            focus: true
            color: Theme.text
            selectionColor: Theme.tint(0.3, Theme.trainA); selectedTextColor: Theme.onTrainAt(0.3)
            font { family: Theme.font; pixelSize: 20; weight: Font.Medium }
            onActiveFocusChanged: if (activeFocus) win.tries = 0
            onTextChanged: {
                if (win.changing) win.lineText = text; else { Calc.ask(text); win.mainText = text }
                win.list.selected = 0
                Clips.from = 0
            }
            cursorDelegate: Rectangle {     // steady: a blinking one would keep redrawing
                width: 2; radius: 1
                color: Theme.tint(0.1, Theme.lineB)
                visible: win.open
            }
            Keys.onPressed: ev => {
                const ctrl = ev.modifiers & Qt.ControlModifier, k = ev.key
                ev.accepted = true
                if (win.changing && (k === Qt.Key_Escape || (text === "" && (k === Qt.Key_Left || k === Qt.Key_Backspace)))) win.back()
                else if (k === Qt.Key_Escape) win.open = false
                else if (k === Qt.Key_Right && !win.changing && !ev.modifiers && cursorPosition === text.length && win.results[win.selected]?.place) win.change()
                else if (k === Qt.Key_Right && !win.changing && !ev.modifiers && cursorPosition === text.length && win.results[win.selected]?.sum) { if (!Calc.pending) text = Calc.carry() }
                else if (k === Qt.Key_Delete && cursorPosition === text.length && win.results[win.selected]?.clip) Clips.remove(win.results[win.selected])
                else if (k === Qt.Key_Return || k === Qt.Key_Enter) win.accept(ctrl || (ev.modifiers & Qt.ShiftModifier))
                else if (k === Qt.Key_Down || k === Qt.Key_Tab || (ctrl && (k === Qt.Key_J || k === Qt.Key_N))) win.move(1)
                else if (k === Qt.Key_Up || k === Qt.Key_Backtab || (ctrl && (k === Qt.Key_K || k === Qt.Key_P))) win.move(-1)
                else if (ctrl && k === Qt.Key_U) input.text = ""
                else ev.accepted = false
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                width: parent.width; elide: Text.ElideRight
                text: win.changing ? win.hint : win.greeting
                color: Theme.faint
                font: input.font
            }
        }
        Rectangle {                     // the ticket: what is being opened
            id: tag
            visible: opacity > 0; opacity: win.leg
            x: 58 - 30 * (1 - win.leg); y: 18
            width: Math.min(230, ticketName.implicitWidth + 46); height: 30; radius: 15
            color: Theme.platform
            border { width: 1.5; color: Theme.ring }
            Text {
                x: 11; anchors.verticalCenter: parent.verticalCenter
                text: Places.glyphOf(win.ticket)
                color: Theme.tint(win.lineT(0), Theme.lineB)
                font { family: Theme.glyphFont; pixelSize: 17 }
            }
            Text {
                id: ticketName
                x: 34; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 46; elide: Text.ElideMiddle
                text: win.ticket?.name ?? ""; textFormat: Text.PlainText
                color: Theme.text
                font { family: Theme.font; pixelSize: 14; weight: Font.Medium }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.back() }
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

        WheelHandler {
            enabled: Clips.shown
            property real acc: 0        // touchpads send many small deltas
            onWheel: ev => {
                acc += ev.angleDelta.y
                while (Math.abs(acc) >= 60) { Clips.scroll(acc > 0 ? -1 : 1); acc -= acc > 0 ? 60 : -60 }
            }
        }

        // ---- the stops ----
        // Two lists side by side: destinations, and the apps to go there with.
        // Changing slides from one to the other.
        Stops {
            id: main
            board: win; results: win.found; rows: win.lineRows     // copies need the two more
            current: !win.changing
            opacity: Math.max(0, 1 - 2.5 * win.leg); x: -60 * win.leg
        }
        Stops {
            id: lines
            board: win; results: win.apps; rows: win.lineRows
            passenger: win.ticket
            current: win.changing
            opacity: Math.max(0, (win.leg - 0.4) / 0.6); x: 60 * (1 - win.leg)
        }
        Text {
            readonly property string kind: win.mainText.startsWith("/") && !win.changing ? "forgotten" : "lost"
            readonly property string say: visible ? Lines.pick(kind) : ""   // a new one each time, not at every letter
            visible: win.results.length === 0
            x: 58; y: win.firstRow + 10
            text: say
            color: Theme.soft
            font { family: Theme.font; pixelSize: 14 }
        }
    }
}
