// The end of the line: opens the control centre. Its sign is two tracks with a
// stop on each; when the centre opens, the stops swap ends.
// While recording, the sign is a red stop button.
// Ring and stops: amber while staying awake. Arc: what is left of the timer.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    required property var screen
    property real t: 0.97
    readonly property bool here: Modes.open && Modes.screen?.name === screen.name
    readonly property bool telling: area.containsMouse && !here && Modes.summary !== ""
    width: 34; height: Theme.barHeight

    Rectangle {                         // where the notification line leaves
        x: parent.width - 17; y: 38; width: 4; height: 10
        visible: Notes.popups.length > 0 && Notes.screen?.name === root.screen.name && !root.here
        color: Notes.lineColor
    }
    Rectangle {
        id: face
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 30; height: 30; radius: 15
        color: Theme.platform
        property real rec: Recorder.active ? 1 : 0
        Behavior on rec { NumberAnimation { duration: 300; easing.type: Easing.InOutCubic } }
        border { width: 1.5; color: Recorder.active ? Theme.red : Modes.awake ? Theme.amber : root.here ? Theme.soft : Theme.ring }
        Behavior on border.color { ColorAnimation { duration: 300 } }

        Item {
            anchors.centerIn: parent
            width: 15; height: 13
            opacity: 1 - face.rec
            property real p: root.here ? 1 : 0
            Behavior on p { NumberAnimation { duration: 300; easing.type: Easing.InOutCubic } }
            Repeater {
                model: 2
                Item {
                    id: way
                    required property int index
                    readonly property real p: index === 0 ? parent.p : 1 - parent.p
                    y: index * 8; width: 15; height: 5
                    Rectangle { y: 1.5; width: 15; height: 2; radius: 1; color: Theme.soft }
                    Rectangle {
                        x: 10 * way.p - 0.5; y: -0.5; width: 6; height: 6; radius: 3
                        color: Modes.awake ? Theme.amber : Theme.text
                        Behavior on color { ColorAnimation { duration: 300 } }
                        border { width: 1; color: Theme.platform }
                    }
                }
            }
        }
        Rectangle {                     // recording: the sign becomes a stop button
            anchors.centerIn: parent
            width: 11; height: 11; radius: 3
            color: Theme.red
            scale: face.rec; opacity: face.rec; visible: opacity > 0
        }
        Shape {
            id: arc
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            property real share: Modes.timerShare
            Behavior on share { NumberAnimation { duration: 500; easing.type: Easing.InOutCubic } }
            visible: share > 0
            ShapePath {
                strokeWidth: 3; strokeColor: Theme.tint(root.t, Theme.lineC); fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 15; centerY: 15; radiusX: 13.5; radiusY: 13.5; startAngle: -90; sweepAngle: 360 * arc.share }
            }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        // While recording, one click stops it; the right button still opens the panel
        onClicked: e => { if (Recorder.active && e.button === Qt.LeftButton && !root.here) Recorder.stop(); else Modes.toggle(root.screen) }
    }
}
