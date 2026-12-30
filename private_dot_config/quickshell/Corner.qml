// The little corner below the left end of the bar: puts the bar away and brings it back.
// Grows when pointed at. It is no larger than the gap around windows, so it covers none.
import QtQuick
import QtQuick.Shapes

MouseArea {
    id: root
    width: 20; height: 20
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    readonly property int reach: containsMouse ? 19 : 12
    property real size: reach
    // Only the triangle itself reacts, not the square around it
    containmentMask: QtObject { function contains(p: point): bool { return p.x >= 0 && p.y >= 0 && p.x + p.y <= root.reach } }
    Behavior on size { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1; fillColor: Theme.panel
            PathPolyline { path: [Qt.point(0, 0), Qt.point(root.size, 0), Qt.point(0, root.size), Qt.point(0, 0)] }
        }
        ShapePath {                     // a piece of line along its edge
            strokeWidth: -1; fillColor: Qt.alpha(Theme.tint(0, Theme.lineA), (root.size - 12) / 7)
            PathPolyline { path: [Qt.point(root.size - 4, 0), Qt.point(root.size, 0), Qt.point(0, root.size), Qt.point(0, root.size - 4), Qt.point(root.size - 4, 0)] }
        }
    }
}
