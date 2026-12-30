// The n-th of a row of little holiday pictures. They are data, see motifs.json and Feasts.motif.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    required property int n
    readonly property var motif: Feasts.motif
    // On Advent Sundays: the first, two, three or all of every four are lit
    readonly property int turn: Math.abs(Feasts.advent ? ((n % 4 + 4) % 4 < Feasts.advent ? 1 : 0) : n) % (motif?.forms.length ?? 1)
    width: motif?.size[0] ?? 0; height: motif?.size[1] ?? 0
    Repeater {
        model: root.motif?.forms[root.turn] ?? []
        Shape {
            id: shape
            required property var modelData
            anchors.fill: parent
            opacity: modelData.alpha ?? 1
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: shape.modelData.fill ? Feasts.role(shape.modelData.fill, root.n) : "transparent"
                strokeColor: shape.modelData.stroke ? Feasts.role(shape.modelData.stroke, root.n) : "transparent"
                strokeWidth: shape.modelData.stroke ? shape.modelData.width ?? 1 : -1
                fillRule: ShapePath.WindingFill     // as in SVG: overlapping petals have no holes
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathSvg { path: shape.modelData.d }
            }
        }
    }
}
