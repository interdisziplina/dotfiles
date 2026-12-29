// A switch in the control centre: a platform. Switched on, a train pulls in from
// the left; switched off, it leaves to the right. Hovered, it takes the room its
// neighbours give up (SwitchRow decides) and shows a second line or some choices.
import QtQuick

Item {
    id: root
    property int glyph
    property string label
    property string detail
    property var choices: []            // [{ t: text, on: bool, f: function, s: function(up) when scrolled }]
    property bool on: false
    property color alert: "transparent" // set to colour the train (recording)
    property bool usable: true
    property real pos: 0.8              // place in palettes that change along the line
    property string mode: "normal"      // normal | wide | icon
    property real modeWidth: 100
    signal toggled()
    signal more()                       // right click
    signal scrolled(bool up)
    signal hovered()

    readonly property color fg: on && alert.a > 0 ? "#ffffff" : on ? Theme.onTrainAt(pos) : Theme.text
    width: modeWidth
    height: 48
    opacity: usable ? 1 : 0.45
    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.InOutCubic } }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.platform
        border { width: 1.5; color: Theme.ring }
    }
    Rectangle {                         // the train
        id: train
        property real head: root.on ? 1 : 0     // its two ends, as shares of the width
        property real tail: 0
        x: root.width * tail
        width: root.width * Math.max(0, head - tail)
        height: Math.min(root.height, width)
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        visible: width > 0.5
        border { width: 1.5; color: Theme.stop }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: root.alert.a > 0 ? root.alert : Theme.tint(root.pos - 0.04, Theme.trainA) }
            GradientStop { position: 1; color: root.alert.a > 0 ? Qt.darker(root.alert, 1.25) : Theme.tint(root.pos + 0.04, Theme.trainB) }
        }
        Component.onCompleted: head = root.on ? 1 : 0       // from here on the animations move it
    }
    onOnChanged: if (on) { depart.stop(); arrive.restart() } else { arrive.stop(); depart.restart() }
    ParallelAnimation {
        id: arrive
        NumberAnimation { target: train; property: "head"; to: 1; duration: 300; easing.type: Easing.OutCubic }
        NumberAnimation { target: train; property: "tail"; to: 0; duration: 300; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: depart
        ParallelAnimation {
            NumberAnimation { target: train; property: "head"; to: 1; duration: 120 }
            NumberAnimation { target: train; property: "tail"; to: 1; duration: 300; easing.type: Easing.InOutCubic }
        }
        PropertyAction { target: train; properties: "head,tail"; value: 0 }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        property real acc: 0
        onEntered: root.hovered()
        onClicked: e => { if (e.button === Qt.RightButton) root.more(); else if (root.usable) root.toggled() }
        onWheel: w => {
            acc += w.angleDelta.y * (w.inverted ? -1 : 1)
            if (Math.abs(acc) >= 120) { root.scrolled(acc > 0); acc = 0 }
        }
    }
    Item {
        anchors.fill: parent
        clip: true
        Text {
            id: icon
            // centred once only the icon is left
            x: root.mode === "icon" ? (root.modeWidth - width) / 2 : 13
            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.InOutCubic } }
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.glyph(root.glyph)
            color: root.on ? root.fg : Theme.soft
            Behavior on color { ColorAnimation { duration: 220 } }
            font { family: Theme.glyphFont; pixelSize: 18 }
        }
        Text {
            x: 36; anchors.verticalCenter: parent.verticalCenter
            text: root.label; textFormat: Text.PlainText
            color: root.fg
            opacity: root.mode === "normal" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on color { ColorAnimation { duration: 220 } }
            font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
        }
        Item {
            x: 40; width: Math.max(0, root.modeWidth - x - 16); height: parent.height
            opacity: root.mode === "wide" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Text {
                y: root.choices.length ? 5 : 7
                width: parent.width; elide: Text.ElideRight
                text: root.choices.length && root.detail ? root.detail : root.label
                textFormat: Text.PlainText
                color: root.fg
                font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Text {
                visible: root.choices.length === 0
                y: 25; width: parent.width; elide: Text.ElideRight
                text: root.detail; textFormat: Text.PlainText
                color: root.fg; opacity: 0.75
                font { family: Theme.font; pixelSize: 11; weight: Font.Medium; features: { "tnum": 1 } }
            }
            Row {
                y: 24; spacing: 5
                Repeater {
                    model: root.choices
                    Rectangle {
                        id: chip
                        required property var modelData
                        width: chipText.implicitWidth + 14; height: 18; radius: 9
                        color: modelData.on ? root.fg : "transparent"
                        border { width: 1; color: Qt.alpha(root.fg, 0.5) }
                        Text {
                            id: chipText
                            anchors.centerIn: parent
                            text: chip.modelData.t; textFormat: Text.PlainText
                            color: !chip.modelData.on ? root.fg : root.on ? Theme.trainA : Theme.ink
                            font { family: Theme.font; pixelSize: 11; weight: Font.Medium }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: chip.modelData.f()
                            property real acc: 0
                            onWheel: w => {
                                if (!chip.modelData.s) { w.accepted = false; return }
                                acc += w.angleDelta.y * (w.inverted ? -1 : 1)
                                if (Math.abs(acc) >= 120) { chip.modelData.s(acc > 0); acc = 0 }
                            }
                        }
                    }
                }
            }
        }
    }
}
