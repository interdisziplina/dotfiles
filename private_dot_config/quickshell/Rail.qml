// A stretch of track with a train you can drag. Used for volume, brightness and
// the timer. `value` is where the system says the train is; while dragging, the
// train follows the pointer instead.
import QtQuick

Item {
    id: root
    property int glyph
    property string text                // on the train
    property real value: 0              // 0..1
    property real pos: 0.8              // place in palettes that change along the line
    property bool dim: false            // muted, or no timer
    property var stops: []              // [{ at: 0..1, t: label }]: click to go there
    property bool dragging: false
    property real aim: 0                // where the pointer holds it
    signal moved(real to)               // while dragging
    signal released(real to)
    signal iconClicked()
    signal scrolled(bool up)

    height: stops.length ? 52 : 34
    readonly property real x0: 34
    readonly property real carWidth: 40
    readonly property real room: width - x0 - carWidth
    readonly property real place: dragging ? aim : Math.max(0, Math.min(1, value))
    property real shown: place
    // Follows the pointer directly; glides when anything else moves it.
    Behavior on shown { enabled: !root.dragging; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    Text {
        x: 4; y: 17 - height / 2
        text: Theme.glyph(root.glyph)
        color: root.dim ? Theme.faint : Theme.soft
        font { family: Theme.glyphFont; pixelSize: 18 }
    }
    Rectangle {
        x: root.x0; y: 14; width: root.width - x; height: 6; radius: 3
        color: Qt.alpha(Theme.ring, 0.55)
        Rectangle {
            width: root.room * root.shown + root.carWidth / 2; height: 6; radius: 3
            color: Theme.tint(root.pos, Theme.lineB)
            opacity: root.dim ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }
    }
    Repeater {
        model: root.stops
        Item {
            required property var modelData
            x: root.x0 + root.carWidth / 2 + root.room * modelData.at
            Rectangle {
                x: -4; y: 13; width: 8; height: 8; radius: 4
                color: Theme.stop; border { width: 2; color: Theme.ink }
            }
            Text {
                x: -width / 2; y: 34
                text: parent.modelData.t
                color: Theme.soft
                font { family: Theme.font; pixelSize: 11; weight: Font.Medium; features: { "tnum": 1 } }
            }
        }
    }
    Rectangle {
        x: root.x0 + root.room * root.shown; y: 6
        width: root.carWidth; height: 22; radius: 11
        color: root.dim ? Theme.platform : Theme.tint(root.pos, Theme.trainA)
        Behavior on color { ColorAnimation { duration: 200 } }
        border { width: 1.5; color: root.dim ? Theme.ring : Theme.stop }
        Text {
            anchors.centerIn: parent
            text: root.text
            color: root.dim ? Theme.soft : Theme.onTrainAt(root.pos)
            font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold; features: { "tnum": 1 } }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        property real acc: 0
        // Snaps to a stop nearby
        function at(x) {
            const v = Math.max(0, Math.min(1, (x - root.x0 - root.carWidth / 2) / root.room))
            const near = root.stops.find(s => Math.abs(s.at - v) * root.room < 7)
            return near ? near.at : v
        }
        onPressed: m => {
            if (m.x < root.x0 - 4) return
            root.aim = at(m.x); root.dragging = true; root.moved(root.aim)
        }
        onPositionChanged: m => { if (root.dragging) { root.aim = at(m.x); root.moved(root.aim) } }
        onReleased: { if (root.dragging) root.released(root.aim); else root.iconClicked(); root.dragging = false }
        onCanceled: root.dragging = false
        onWheel: w => {
            acc += w.angleDelta.y * (w.inverted ? -1 : 1)
            if (Math.abs(acc) >= 120) { root.scrolled(acc > 0); acc = 0 }
        }
    }
}
