// A live copy of a screen, four frames late. A picture of the laptop may arrive before the
// news that another workspace is coming into view. Being late, it is not on show yet when
// the news is there, and then never will be: frozen at once leaves the older one standing.
import QtQuick
import Quickshell.Wayland

Item {
    id: root
    property var source: null
    property bool asleep: false         // takes no pictures
    property bool frozen: false         // shows no new ones; ends a little later than asleep
    property bool ready: false          // there is something to show
    property bool renew: false
    property int seen: 0                // which of the four is on show
    property int fresh: 0               // how many of the others are filled since the start or the last pause
    onSourceChanged: { ready = false; fresh = 0 }
    onFrozenChanged: fresh = 0

    ScreencopyView {
        id: view
        anchors.centerIn: parent
        constraintSize: Qt.size(root.width, root.height)
        captureSource: root.renew ? null : root.source
        live: !root.asleep
        paintCursor: true
    }
    // After a failure (a screen that was off, say) it gives up; so ask anew.
    readonly property bool stalled: source !== null && !asleep && !view.hasContent
    Timer {
        running: root.stalled; repeat: true; interval: 1000
        onTriggered: { root.renew = true; root.renew = false }
    }
    // They take turns: each frame one takes the newest picture, and the one with the oldest is seen.
    Repeater {
        id: ring
        model: 4
        ShaderEffectSource {
            required property int index
            anchors.fill: view
            sourceItem: view; hideSource: true
            live: false
            opacity: root.ready && index === root.seen ? 1 : 0
        }
    }
    FrameAnimation {
        running: root.source !== null && !root.frozen && view.hasContent
        onTriggered: {
            // First replace what was left over from before, unseen
            if (root.fresh < 3) { root.fresh++; ring.itemAt((root.seen + root.fresh) % 4).scheduleUpdate(); return }
            ring.itemAt(root.seen).scheduleUpdate()
            root.seen = (root.seen + 1) % 4
            root.ready = true
        }
    }
}
