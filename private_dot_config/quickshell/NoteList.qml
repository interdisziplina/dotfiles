// Under the calendar: what was missed, and the do-not-disturb switch.
import QtQuick
import Quickshell.Widgets

Item {
    id: root
    property alias list: list
    property string calm: ""            // said when nothing was missed
    height: 44 + (list.count > 0 ? list.height + 12 : 0)

    Rectangle { x: 16; width: parent.width - 32; height: 1; color: Theme.platform }
    Text {
        x: 24; y: 14
        text: list.count === 0 ? calm : list.count + " missed"
        color: list.count === 0 ? Theme.soft : Theme.text
        font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
    }
    Row {
        anchors { right: parent.right; rightMargin: 18 }
        y: 10; spacing: 6
        Repeater {
            model: [
                { t: "Clear", on: false, show: list.count > 0, f: () => Notes.clear() },
                { t: "Quiet", on: Notes.dnd, show: true, f: () => { Notes.dnd = !Notes.dnd } }
            ]
            Rectangle {
                id: chip
                required property var modelData
                visible: modelData.show
                width: chipText.implicitWidth + 20; height: 24; radius: 12
                color: modelData.on ? Theme.tint(0.85, Theme.trainB) : Theme.platform
                border { width: 1; color: Theme.ring }
                Text {
                    id: chipText
                    anchors.centerIn: parent
                    text: chip.modelData.t
                    color: chip.modelData.on ? Theme.onTrainAt(0.85) : Theme.soft
                    font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: chip.modelData.f() }
            }
        }
    }
    ListView {
        id: list
        x: 16; y: 44
        width: parent.width - 32
        height: Math.min(contentHeight, 300)
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: Notes.missed
        delegate: Rectangle {
            id: item
            required property var modelData
            width: list.width
            height: text.height + 16; radius: 12
            color: Theme.platform
            IconImage { x: 10; y: 10; implicitSize: 20; source: item.modelData?.icon ?? "" }
            Column {
                id: text
                x: 40; y: 8; width: parent.width - 50
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: item.modelData?.summary ?? ""; textFormat: Text.PlainText
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    visible: text !== ""
                    wrapMode: Text.Wrap; maximumLineCount: 2
                    text: item.modelData?.body ?? ""; textFormat: Text.StyledText
                    color: Theme.soft
                    font { family: Theme.font; pixelSize: 12 }
                }
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: m => m.button === Qt.LeftButton ? Notes.open(item.modelData) : Notes.dismiss(item.modelData)
            }
        }
    }
    Rectangle {                         // where you are in a long list
        visible: list.contentHeight > list.height
        x: root.width - 9; width: 3; radius: 1.5
        y: list.y + list.visibleArea.yPosition * list.height
        height: list.visibleArea.heightRatio * list.height
        color: Theme.ring
    }
}
