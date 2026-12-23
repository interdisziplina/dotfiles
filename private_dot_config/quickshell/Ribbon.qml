// One stripe of a line along `route`. Its colour runs from position t0 to t1 of
// the palette between (fromX, fromY) and (toX, toY).
// (Its own file because Quickshell cannot hot-reload newly added inline components.)
import QtQuick
import QtQuick.Shapes

ShapePath {
    id: ribbon
    required property int lane
    required property var route
    property real fromX: 0
    property real fromY: 0
    property real toX: 0
    property real toY: 0
    property real t0: 0
    property real t1: 1
    strokeWidth: -1
    fillGradient: LinearGradient {
        x1: ribbon.fromX; y1: ribbon.fromY; x2: ribbon.toX; y2: ribbon.toY
        GradientStop { position: 0/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 0/16, ribbon.lane) }
        GradientStop { position: 1/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 1/16, ribbon.lane) }
        GradientStop { position: 2/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 2/16, ribbon.lane) }
        GradientStop { position: 3/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 3/16, ribbon.lane) }
        GradientStop { position: 4/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 4/16, ribbon.lane) }
        GradientStop { position: 5/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 5/16, ribbon.lane) }
        GradientStop { position: 6/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 6/16, ribbon.lane) }
        GradientStop { position: 7/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 7/16, ribbon.lane) }
        GradientStop { position: 8/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 8/16, ribbon.lane) }
        GradientStop { position: 9/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 9/16, ribbon.lane) }
        GradientStop { position: 10/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 10/16, ribbon.lane) }
        GradientStop { position: 11/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 11/16, ribbon.lane) }
        GradientStop { position: 12/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 12/16, ribbon.lane) }
        GradientStop { position: 13/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 13/16, ribbon.lane) }
        GradientStop { position: 14/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 14/16, ribbon.lane) }
        GradientStop { position: 15/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 15/16, ribbon.lane) }
        GradientStop { position: 16/16; color: Theme.stripe(ribbon.t0 + (ribbon.t1 - ribbon.t0) * 16/16, ribbon.lane) }
    }
    PathPolyline { path: Theme.band(ribbon.route, Theme.lanes[ribbon.lane][0], Theme.lanes[ribbon.lane][1]) }
}
