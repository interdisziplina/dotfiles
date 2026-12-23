import QtQuick
import Quickshell

PopupWindow {
    id: root
    property date today
    property int offset: 0
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int lead: (first.getDay() + 6) % 7    // weeks start on Monday
    onVisibleChanged: if (visible) offset = 0

    implicitWidth: 300; implicitHeight: 302 + notes.height
    color: "transparent"
    grabFocus: true

    property alias face: face
    Rectangle {
        id: face
        anchors.fill: parent
        radius: 16
        color: Theme.panel
        border { width: 2; color: Theme.ring }

        MouseArea {
            id: months
            width: parent.width; height: 262    // the calendar only, not the list below
            property real acc: 0                // touchpads send many small deltas
            onWheel: w => {
                acc += w.angleDelta.y
                if (Math.abs(acc) >= 120) { root.offset += acc > 0 ? -1 : 1; acc = 0 }
            }
        }
        Text {
            x: 24; y: 14
            text: Qt.formatDate(root.first, "MMMM yyyy")
            color: Theme.text
            font { family: Theme.font; pixelSize: 16; weight: Font.Bold }
        }
        Row {
            anchors { right: parent.right; rightMargin: 20 }
            y: 12; spacing: 10
            Repeater {
                model: [{ t: "‹", d: -1 }, { t: "›", d: 1 }]
                Text {
                    required property var modelData
                    text: modelData.t
                    width: 18; horizontalAlignment: Text.AlignHCenter
                    color: Theme.soft
                    font { family: Theme.font; pixelSize: 20; weight: Font.Bold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.offset += parent.modelData.d }
                }
            }
        }
        Grid {
            x: 31; y: 46
            columns: 7
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Text {
                    required property string modelData
                    width: 34; height: 24
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData; color: Theme.soft
                    font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
                }
            }
            Repeater {
                model: 42
                Rectangle {
                    required property int index
                    readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), 1 - root.lead + index)
                    readonly property bool isToday: day.toDateString() === root.today.toDateString()
                    width: 34; height: 29; radius: 14
                    color: isToday ? Theme.tint(0.85, Theme.trainB) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: parent.day.getDate()
                        color: parent.isToday ? Theme.onTrainAt(0.85) : Theme.text
                        opacity: parent.day.getMonth() === root.first.getMonth() ? 1 : 0.3
                        font { family: Theme.font; pixelSize: 13; weight: parent.isToday ? Font.Bold : Font.Medium }
                    }
                }
            }
        }
        Row {                           // colour schemes
            anchors.horizontalCenter: parent.horizontalCenter
            y: 268
            spacing: 5
            Repeater {
                model: Theme.names
                Rectangle {
                    id: swatch
                    required property string modelData
                    readonly property var pal: Theme.palettes[modelData]
                    width: 36; height: 20; radius: 10
                    color: pal.ink
                    border { width: Theme.current === modelData ? 2 : 1; color: Theme.current === modelData ? Theme.text : Theme.ring }
                    Row {
                        anchors.centerIn: parent
                        spacing: 2
                        Repeater {
                            model: Theme.sample(swatch.modelData)
                            Rectangle { required property color modelData; width: 6; height: 6; radius: 3; color: modelData }
                        }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.set(swatch.modelData) }
                }
            }
        }
        NoteList {
            id: notes
            y: 302; width: parent.width
        }
    }
}
