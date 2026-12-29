// Where you have been: one stop per workspace, the bigger the longer you stayed.
// Hours only show when pointing at a stop.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property var log: ({ t: {}, n: 0, most: 0 })    // from Travel.sum
    property string label
    property int looked: 0              // the stop under the pointer
    height: 84

    readonly property real gap: (width - 60) / 9
    function stopX(i) { return 30 + gap * i }

    Rectangle { x: 16; width: parent.width - 32; height: 1; color: Theme.platform }
    Text {
        x: 24; y: 11
        text: root.label
        color: Theme.soft
        font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
    }
    Text {
        anchors { right: parent.right; rightMargin: 24 }
        y: 12
        text: root.looked > 0 ? root.looked + " · " + (root.log.t[root.looked] ? Travel.span(root.log.t[root.looked]) : "not visited")
            : root.log.most <= 0 ? "no trips yet" : root.log.n === 1 ? "1 trip" : root.log.n + " trips"
        color: root.looked > 0 ? Theme.text : Theme.faint
        font { family: Theme.font; pixelSize: 12; weight: Font.Medium; features: { "tnum": 1 } }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        readonly property var route: [Qt.point(16, 49), Qt.point(root.width - 16, 49)]
        id: line
        ShapePath { strokeWidth: -1; fillColor: Theme.ink; PathPolyline { path: Theme.band(line.route, -5, 5) } }
        Ribbon { lane: 0; route: line.route; toX: root.width; t0: 0.05; t1: 0.97 }
        Ribbon { lane: 1; route: line.route; toX: root.width; t0: 0.05; t1: 0.97 }
        Ribbon { lane: 2; route: line.route; toX: root.width; t0: 0.05; t1: 0.97 }
    }
    Repeater {
        model: 10
        Item {
            id: stop
            required property int index
            readonly property real share: root.log.most > 0 ? (root.log.t[index + 1] ?? 0) / root.log.most : 0
            readonly property real t: 0.05 + 0.92 * x / root.width
            property real size: share > 0 ? 8 + 11 * Math.sqrt(share) : 6     // by area
            Behavior on size { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            x: root.stopX(index); y: 49
            Rectangle {
                anchors.centerIn: parent
                width: stop.size; height: width; radius: width / 2
                color: stop.share > 0 ? Theme.tint(stop.t, Theme.trainB) : Theme.stop
                border { width: stop.share > 0 ? 1.5 : 1; color: stop.share > 0 ? Theme.stop : Theme.ink }
            }
            Text {
                x: -width / 2; y: 15
                text: stop.index + 1
                color: root.looked === stop.index + 1 ? Theme.text : stop.share > 0 ? Theme.soft : Theme.faint
                font { family: Theme.font; pixelSize: 11; weight: Font.Medium }
            }
        }
    }
    MouseArea {
        x: 30 - root.gap / 2; y: 32; width: root.gap * 10; height: parent.height - y
        hoverEnabled: true
        onPositionChanged: m => root.looked = Math.max(1, Math.min(10, 1 + Math.floor(m.x / root.gap)))
        onExited: root.looked = 0
    }
}
