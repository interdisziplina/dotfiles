// The wire that lights and bunting hang from in a tunnel (see Tunnel.qml).
import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    required property var tunnel
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: 1; strokeColor: Qt.alpha(Theme.soft, 0.6); fillColor: "transparent"
        PathPolyline {
            path: {
                const half = root.tunnel.half, p = [], n = Math.max(2, Math.ceil(half / 2))
                for (let i = 0; i <= n; i++) { const x = half * (2 * i / n - 1); p.push(Qt.point(x, root.tunnel.wireY(x))) }
                return p
            }
        }
    }
}
