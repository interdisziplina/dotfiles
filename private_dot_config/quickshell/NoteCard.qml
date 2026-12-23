// A notification on screen: a card joined to a stop on the branch line. The
// stretch of track beside it runs out as its time does.
import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: root
    required property var modelData
    readonly property var e: modelData
    property int rank: 0                // place among the cards that are staying
    property real slot: 0               // where it belongs
    property bool arrived: false
    readonly property bool waiting: rank >= Notes.maxShown
    readonly property color accent: e.critical ? Theme.red : Theme.tint(0.97 - 0.12 * rank, Theme.lineB)
    readonly property real cardWidth: width - 44
    readonly property real trackX: width - 23

    height: face.height
    y: arrived ? slot : -height
    opacity: !arrived || e.leaving || waiting ? 0 : 1
    visible: opacity > 0
    enabled: !e.leaving && !waiting
    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.InOutQuad } }
    Component.onCompleted: Qt.callLater(() => { root.arrived = true })
    onHeightChanged: e.h = height

    // the track beside the card
    Rectangle {
        x: root.trackX - 2; width: 4
        height: root.height + 10
        color: Theme.platform
        Rectangle {
            width: 4
            height: parent.height * (root.e.total > 0 ? Math.max(0, root.e.left / root.e.total) : 1)
            color: root.accent
        }
    }
    Rectangle {                         // siding to the card
        x: root.cardWidth; y: 24; height: 4
        width: root.trackX - x
        color: root.accent
    }
    Rectangle {
        x: root.trackX - 6; y: 20; width: 12; height: 12; radius: 6
        color: Theme.stop
        border { width: 2.5; color: Theme.ink }
    }

    Rectangle {
        id: face
        width: root.cardWidth
        height: Math.max(52, words.height + 22 + (buttons.visible ? buttons.height + 10 : 0))
        radius: 16
        color: Theme.panel
        border { width: root.e.critical ? 2 : 1.5; color: root.e.critical ? Theme.red : Qt.alpha(root.accent, 0.55) }
        x: root.e.leaving ? 40 : drag.active ? Math.max(0, drag.activeTranslation.x) : 0
        Behavior on x { enabled: !drag.active; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        HoverHandler { onHoveredChanged: root.e.paused = hovered }
        DragHandler {                   // swipe right to dismiss
            id: drag
            target: null
            yAxis.enabled: false
            onActiveChanged: if (!active && activeTranslation.x > 80) Notes.dismiss(root.e)
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: m => m.button === Qt.LeftButton ? Notes.open(root.e) : Notes.dismiss(root.e)
        }

        ClippingRectangle {
            id: picture
            x: 13; y: 12; width: 30; height: 30
            radius: root.e.picture ? 15 : 0
            color: "transparent"
            visible: root.e.icon !== ""
            IconImage { anchors.fill: parent; source: root.e.icon; asynchronous: true }
        }
        Rectangle {                     // no icon: a lettered stop
            visible: root.e.icon === ""
            x: 13; y: 12; width: 30; height: 30; radius: 15
            color: root.accent
            Text {
                anchors.centerIn: parent
                text: root.e.app === "Battery" ? Theme.glyph(0xF0083) : (root.e.app || "?").charAt(0).toUpperCase()
                color: Theme.ink
                font { family: root.e.app === "Battery" ? Theme.glyphFont : Theme.font; pixelSize: 16; weight: Font.Bold }
            }
        }
        Column {
            id: words
            x: 54; y: 10
            width: parent.width - x - 14
            spacing: 1
            Text {
                width: parent.width; elide: Text.ElideRight
                visible: text !== ""
                text: root.e.app; textFormat: Text.PlainText
                color: Theme.soft
                font { family: Theme.font; pixelSize: 11; weight: Font.Medium }
            }
            Text {
                width: parent.width; elide: Text.ElideRight
                wrapMode: Text.Wrap; maximumLineCount: 2
                text: root.e.summary; textFormat: Text.PlainText
                color: Theme.text
                font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
            }
            Text {
                width: parent.width; elide: Text.ElideRight
                visible: text !== ""
                wrapMode: Text.Wrap; maximumLineCount: 4
                text: root.e.body; textFormat: Text.StyledText
                color: Theme.text; opacity: 0.82
                linkColor: root.accent
                onLinkActivated: url => { if (/^https?:/.test(url)) Quickshell.execDetached(["xdg-open", url]) }
                font { family: Theme.font; pixelSize: 13 }
            }
        }
        Flow {
            id: buttons
            visible: root.e.actions.length > 0
            x: 54; y: words.y + words.height + 9
            width: parent.width - x - 14
            spacing: 6
            Repeater {
                model: root.e.actions
                Rectangle {
                    id: button
                    required property var modelData
                    width: Math.min(label.implicitWidth + 22, buttons.width); height: 26; radius: 13
                    color: press.containsMouse ? Qt.alpha(root.accent, 0.35) : Theme.platform
                    border { width: 1; color: Theme.ring }
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Text {
                        id: label
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 16); elide: Text.ElideRight
                        text: button.modelData.text; textFormat: Text.PlainText
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
                    }
                    MouseArea {
                        id: press
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { button.modelData.invoke(); Notes.dismiss(root.e) }
                    }
                }
            }
        }
    }
}
