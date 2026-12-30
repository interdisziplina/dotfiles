// The popup under the date: a month, the travel log and what was missed.
// Scroll or click the arrows for other months.
import QtQuick
import Quickshell

PopupWindow {
    id: root
    property date today
    property int offset: 0              // months from now
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int lead: (first.getDay() + 6) % 7    // weeks start on Monday
    onVisibleChanged: if (visible) { offset = 0; looked = -1; notes.calm = Lines.pick("calm") }

    implicitWidth: 300; implicitHeight: travel.y + travel.height + notes.height
    color: "transparent"
    grabFocus: true

    // The travel log: of the day pointed at, else of this week, or of the month if turned to another
    property int looked: -1             // the day under the pointer, counted from the first one shown
    readonly property date monday: new Date(today.getFullYear(), today.getMonth(), today.getDate() - (today.getDay() + 6) % 7)
    function dayAt(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - lead + i) }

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
                    readonly property date day: root.dayAt(index)
                    readonly property bool isToday: day.toDateString() === root.today.toDateString()
                    width: 34; height: 29; radius: 14
                    color: isToday ? Theme.tint(0.85, Theme.trainB) : hover.hovered ? Theme.platform : "transparent"
                    HoverHandler {
                        id: hover
                        onHoveredChanged: if (hovered) root.looked = index; else if (root.looked === index) root.looked = -1
                    }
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
        Item {                          // the holiday, on such days only
            id: feast
            y: 264; width: parent.width; height: Feasts.title ? 44 : 0
            visible: height > 0
            Rectangle { x: 16; width: parent.width - 32; height: 1; color: Theme.platform }
            Row {
                anchors.centerIn: parent
                spacing: 10
                Loader {
                    anchors.verticalCenter: parent.verticalCenter
                    active: Feasts.motif !== null || Feasts.today === "easter"
                    visible: active
                    sourceComponent: Feasts.motif ? picture : egg
                    Component { id: picture; Motif { n: 0 } }
                    Component { id: egg; Egg { n: 0 } }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Feasts.title
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
                }
            }
        }
        TravelMap {
            id: travel
            y: feast.y + feast.height; width: parent.width
            label: root.looked >= 0 ? Qt.formatDate(root.dayAt(root.looked), "ddd, d MMMM") : root.offset === 0 ? "This week" : Qt.formatDate(root.first, "MMMM")
            log: !root.visible ? { t: {}, n: 0, most: 0 }
                : root.looked >= 0 ? Travel.sum(root.dayAt(root.looked), 1)
                : root.offset === 0 ? Travel.sum(root.monday, 7)
                : Travel.sum(root.first, new Date(root.first.getFullYear(), root.first.getMonth() + 1, 0).getDate())
        }
        NoteList {
            id: notes
            y: travel.y + travel.height; width: parent.width
        }
    }
}
