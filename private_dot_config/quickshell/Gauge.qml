// A stretch of track between two stops; the coloured part is the value.
// On hover it can grow to show two lines of detail while the others shrink to
// their icons (GaugeRow decides who gets which width).
import QtQuick

Item {
    id: root
    property int glyph                  // code point, see Theme.glyph
    property string label
    property real value: 0              // percent
    property bool train: false          // one runs at the end of the coloured part
    property real veil: 1               // fades icon and label, to change them unseen
    property real reserve: 0            // room for something at the right when wide
    property color line: Theme.lineA
    property int cell: 60               // width in normal mode
    property bool expandable: false     // has details to show on hover
    property color accent: "transparent"    // set to colour icon and label (a mild warning)
    readonly property bool accented: accent.a > 0
    property bool alarm: false              // fills the whole gauge in the warning colour
    // Pulses a few times when the alarm starts and on every further change,
    // then stays solid: impossible to miss, but no endless animation.
    onAlarmChanged: if (alarm) pulse.restart(); else pulse.stop()
    onLabelChanged: if (alarm) pulse.restart()
    property string detail1: label      // the two lines when wide
    property string detail2
    property string mode: "normal"      // normal | wide | icon
    property real modeWidth: cell
    signal clicked(int button)
    signal scrolled(bool up)
    signal hovered()

    width: modeWidth
    height: Theme.barHeight
    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.InOutCubic } }

    Rectangle {
        id: plate
        visible: root.alarm
        x: 2; y: 4; width: root.width - 5; height: 28; radius: 8
        color: Theme.red
        SequentialAnimation {
            id: pulse
            loops: 5
            onStopped: plate.opacity = 1
            NumberAnimation { target: plate; property: "opacity"; to: 0.25; duration: 420; easing.type: Easing.InOutSine }
            NumberAnimation { target: plate; property: "opacity"; to: 1; duration: 420; easing.type: Easing.InOutSine }
        }
    }
    Item {
        id: content
        x: 6; width: Math.max(0, root.width - 8); height: 34
        clip: true
        Text {
            id: icon
            y: 8
            opacity: root.veil
            text: Theme.glyph(root.glyph)
            color: root.alarm ? "#ffffff" : root.accented ? root.accent : root.mode === "wide" ? Theme.text : Theme.soft
            font { family: Theme.glyphFont; pixelSize: 15 }
        }
        Text {
            x: icon.width + 4; y: 9
            width: Math.max(0, root.cell - icon.width - 11)
            text: root.label; textFormat: Text.PlainText      // may be a song title, set by any website
            elide: Text.ElideRight
            color: root.alarm ? "#ffffff" : root.accented ? root.accent : Theme.text
            property real shown: root.mode === "normal" ? 1 : 0
            Behavior on shown { NumberAnimation { duration: 160 } }
            opacity: shown * root.veil
            font { family: Theme.font; pixelSize: 12; weight: Font.Medium; features: { "tnum": 1 } }
        }
        Column {
            x: icon.width + 7; y: 2
            width: Math.max(0, root.modeWidth - icon.width - 22 - root.reserve)
            opacity: root.mode === "wide" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: root.detail1; textFormat: Text.PlainText
                color: root.alarm ? "#ffffff" : Theme.text
                font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: root.detail2; textFormat: Text.PlainText
                color: root.alarm ? "#ffffff" : Theme.soft
                font { family: Theme.font; pixelSize: 11; weight: Font.Medium; features: { "tnum": 1 } }
            }
        }
    }
    Rectangle {
        y: Theme.lowY - 2
        width: parent.width; height: 4
        color: Theme.platform
        Rectangle {
            height: parent.height
            width: parent.width * Math.max(0, Math.min(100, root.value)) / 100
            color: root.line
        }
    }
    Rectangle {
        visible: root.train
        width: 16; height: 8; radius: 4
        x: 4 + (parent.width - width - 6) * Math.max(0, Math.min(100, root.value)) / 100; y: Theme.lowY - 4
        z: 1
        color: root.line
        border { width: 1.5; color: Theme.stop }
    }
    Rectangle {                         // the stop
        x: -4; y: Theme.lowY - 4
        width: 8; height: 8; radius: 4
        color: Theme.stop
        border { width: 2; color: Theme.ink }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        property real acc: 0            // touchpads send many small deltas
        onEntered: root.hovered()
        onClicked: e => root.clicked(e.button)
        onWheel: w => {
            acc += w.angleDelta.y * (w.inverted ? -1 : 1)
            if (Math.abs(acc) >= 120) { root.scrolled(acc > 0); acc = 0 }
        }
    }
}
