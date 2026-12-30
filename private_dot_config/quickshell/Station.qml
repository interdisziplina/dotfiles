// One workspace. Occupied: a platform with its windows' icons. Empty: a tick.
// Icons can be pulled over to another workspace (see Carry.qml).
import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
    id: root
    required property int wsId
    property real pos: 0                // 0..1 along the bar
    property bool here: false           // the train is in this station

    required property Carry carry
    // An icon hovers here, or has been dropped but is not in the list yet
    readonly property bool guest: carry.over === wsId && !windows.includes(carry.w)

    // null as long as nothing is on it: Hyprland creates workspaces when needed
    readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
    readonly property var windows: ws ? ws.toplevels.values : []
    // Once an icon is let go, both stations count as if the window had moved already. So one
    // shrinks at the very moment the other grows, however long Hyprland takes.
    readonly property int count: {
        const n = windows.length
        if (!carry.dropped) return n
        const there = windows.includes(carry.w)
        return carry.over === wsId ? n + !there : carry.from === wsId ? n - there : n
    }
    readonly property bool shared: Sharing.ws === wsId      // with the beamer
    readonly property bool open: count > 0 || here || shared
    readonly property int maxIcons: 5
    readonly property bool elsewhere: !here && (ws?.active ?? false)  // shown on another monitor

    // Where the width is heading, reckoned rather than read from the row, which gets there in steps. The train aims for this, not for the animated
    // width, so that it moves in one sweep instead of chasing a moving target.
    readonly property real finalWidth: open ? 18 + number.implicitWidth + (shared ? 5 + sign.width : 0) + 25 * Math.min(count, maxIcons) + (count > maxIcons ? 5 + more.implicitWidth : 0) : 12
    width: finalWidth
    height: Theme.barHeight
    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    function go() { Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })") }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton      // right: share it with the beamer, or no longer
        onClicked: e => { if (e.button === Qt.RightButton) Sharing.toggle(root.wsId); else if (root.shared && Sharing.paused) Sharing.resume(); else root.go() }
    }

    // empty stop
    Rectangle {
        opacity: root.open ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        anchors.centerIn: parent
        width: 6; height: 6; radius: 3
        color: Theme.stop
        border { width: 1; color: Theme.ink }
        Loader {                        // hidden at Easter, in plain sight
            anchors.centerIn: parent
            active: Feasts.today === "easter"
            sourceComponent: Egg { n: root.wsId }
        }
        Loader {
            anchors.centerIn: parent
            active: Feasts.motif?.place === "station"
            sourceComponent: Motif { n: root.wsId }
        }
    }

    // Marked while an icon hovers here: it looks like the active one, but keeps its width.
    // An empty stop gets a round sign, which grows into the platform once the window is there.
    Rectangle {
        opacity: root.guest ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        anchors.centerIn: parent
        width: Math.max(32, root.width); height: 32; radius: 16
        border { width: 2; color: Theme.text }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.tint(root.pos, Theme.trainA) }
            GradientStop { position: 1; color: Theme.tint(root.pos, Theme.trainB) }
        }
    }

    // icons sit above the train (which Bar.qml draws between platform and icons)
    Row {
        id: row
        opacity: root.open ? 1 : 0      // an empty stop's number fades in as the train arrives
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.InOutQuad } }
        x: 9                            // where it stays while the platform grows
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Text {
            id: number
            anchors.verticalCenter: parent.verticalCenter
            text: root.wsId
            color: root.here || root.guest ? Theme.onTrainAt(root.pos) : Theme.soft
            font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
        }
        Text {
            id: sign
            width: 16; horizontalAlignment: Text.AlignHCenter     // the same for both signs
            visible: root.shared
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.glyph(Sharing.paused ? 0xF0717 : 0xF042E)        // frozen: a snowflake; else a projector
            color: Sharing.paused ? Theme.amber : root.here || root.guest ? Theme.onTrainAt(root.pos) : Theme.soft
            font { family: Theme.glyphFont; pixelSize: 15 }
        }
        Repeater {
            model: ScriptModel { values: root.windows.slice(0, root.maxIcons) }
            Item {
                id: win
                required property var modelData
                width: 20; height: 20
                anchors.verticalCenter: parent.verticalCenter
                // While carried: a trace at the old place, nothing yet at the new one
                opacity: root.carry.w !== modelData ? 1 : root.wsId === root.carry.from ? 0.25 : 0
                scale: area.containsMouse && !root.carry.held ? 1.2 : 1
                Behavior on scale { NumberAnimation { duration: 120 } }

                AppIcon { w: win.modelData }
                Rectangle {
                    visible: win.modelData.urgent
                    anchors { right: parent.right; top: parent.top; margins: -2 }
                    width: 8; height: 8; radius: 4; color: Theme.amber
                    border { width: 1; color: Theme.ink }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: pulled ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton     // the right one only so that it does not share by mistake
                    property bool pulled: false
                    property point grip         // where it was pressed
                    onPressed: e => { pulled = false; grip = Qt.point(e.x, e.y) }
                    onPositionChanged: e => {
                        if (!(e.buttons & Qt.LeftButton)) return
                        if (!pulled && Math.hypot(e.x - grip.x, e.y - grip.y) > 6) {
                            pulled = true
                            root.carry.lift(win.modelData, root.wsId, row.x + win.x)
                        }
                        if (pulled) root.carry.move(mapToItem(root.carry.parent, e.x - grip.x + 10, e.y - grip.y + 10), mapToItem(root.carry.parent, e.x, e.y))
                    }
                    onReleased: if (pulled) root.carry.drop()
                    onCanceled: if (pulled) root.carry.cancel()
                    // The window was closed or moved by something else meanwhile
                    Component.onDestruction: if (pulled && root.carry?.held) root.carry.cancel()
                    onClicked: e => {
                        if (pulled) return
                        if (e.button === Qt.MiddleButton) win.modelData.wayland?.close()
                        else if (e.button === Qt.LeftButton) Sys.focusWindow(win.modelData)
                    }
                }
            }
        }
        Text {
            id: more
            visible: root.count > root.maxIcons
            anchors.verticalCenter: parent.verticalCenter
            text: "+" + (root.count - root.maxIcons)
            color: root.here || root.guest ? Theme.onTrainAt(root.pos) : Theme.soft
            font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
        }
    }
}
