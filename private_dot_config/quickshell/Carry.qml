// A window on its way to another workspace: its icon, pulled off one station and
// dropped on another. The station below it is marked; let go elsewhere, it glides back.
import QtQuick
import Quickshell.Hyprland

AppIcon {
    id: root
    required property var stops      // the Repeater with the ten stops
    required property var settled       // n -> settled width of the first n stops, with gaps
    property real rowX: 0               // left edge of the first stop
    property real rowGap: 0             // between two stops

    property int from: 0                // workspace it was taken from
    property int over: 0                // workspace it is above, 0: none
    property bool held: false           // the mouse has it; otherwise it glides to its place
    property bool dropped: false        // let go above another station
    property bool gliding: false
    property real homeX: 0              // its old place, seen from its station
    property point at                   // the middle of the icon while held
    readonly property Item goal: over ? stops.itemAt(over - 1) : null

    readonly property int place: goal ? goal.windows.indexOf(w) : -1    // among the icons there
    onPlaceChanged: if (place >= 0 && !held && w) settle.restart()

    // Where it comes to rest; taken for the last one until Hyprland has moved the window
    readonly property real restX: {
        if (!goal) return rowX + settled(from - 1) + homeX
        const n = Math.min(goal.count, goal.maxIcons)
        return rowX + settled(over - 1) + goal.finalWidth - 29 - (place < 0 ? 0 : 25 * Math.max(0, n - 1 - place))
    }
    visible: w !== null
    x: held ? at.x - 10 : restX
    y: held ? Math.max(2, Math.min(Theme.barHeight - 2, at.y - 10)) : 14
    scale: held ? 1.25 : 1
    // Beyond the icons a station can show it only adds to the number
    opacity: !held && goal && (place < 0 ? goal.count > goal.maxIcons : place >= goal.maxIcons) ? 0 : 1
    Behavior on x { enabled: root.gliding; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: root.gliding; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on opacity { enabled: root.gliding; NumberAnimation { duration: 200 } }

    function lift(win, id, home) {
        settle.stop()
        gliding = false; dropped = false
        over = 0; from = id; homeX = home
        w = win
        held = true
    }
    function move(p, mouse) {
        at = p
        let hit = 0
        if (mouse.y < Theme.barHeight + 12 && mouse.x >= 0) {
            let right = rowX - rowGap / 2
            for (let i = 0; i < stops.count && !hit; i++) {
                right += stops.itemAt(i).finalWidth + rowGap
                if (mouse.x < right) hit = i + 1
            }
        }
        over = hit === from ? 0 : hit
    }
    function drop() {
        if (!held) return
        gliding = true                  // first, so that the way there is animated
        held = false
        dropped = over > 0
        if (over && w) Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + over + ', follow = false, window = "address:0x' + w.address.replace(/^0x/, "") + '" })')
        settle.tries = 0
        settle.restart()
    }
    function cancel() { over = 0; drop() }

    // The real icon takes over once both the glide and Hyprland are done
    Timer {
        id: settle
        property int tries: 0
        interval: 280; repeat: true
        onTriggered: {
            if (root.goal?.guest && ++tries < 4) return
            if (root.goal?.guest) { root.dropped = false; root.over = 0; return }     // not moved: back home
            stop()
            root.gliding = false        // first, so that nothing goes on moving unseen
            root.dropped = false; root.w = null; root.over = 0
        }
    }
}
