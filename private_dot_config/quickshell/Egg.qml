// An Easter egg, in place of an empty station's dot. The n-th has its own colour and pattern.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    required property int n
    width: 10; height: 13
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1; strokeColor: Theme.ink; fillColor: Feasts.colour(root.n)
            startX: 0.5; startY: 8
            PathArc { x: 9.5; y: 8; radiusX: 4.5; radiusY: 7.5 }
            PathArc { x: 0.5; y: 8; radiusX: 4.5; radiusY: 4.5 }
        }
    }
    Rectangle {                         // a band around it, or dots
        visible: root.n % 2 === 0
        x: 1; y: 6.5; width: 8; height: 2
        color: Theme.ink
    }
    Repeater {
        model: root.n % 2 ? [[4, 3], [2, 7], [6, 7]] : []
        Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: 2; height: 2; radius: 1; color: Theme.ink }
    }
}
