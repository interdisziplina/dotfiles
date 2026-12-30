// The music stop: a train runs along the track as the piece plays. Pointing at it
// shows artist, time and the controls; the track itself can be clicked to seek.
import QtQuick

Gauge {
    id: root
    readonly property var player: Sys.player
    readonly property bool playing: player?.isPlaying ?? false
    readonly property real length: player?.lengthSupported ? player.length : 0
    // Endless streams may give an absurd length; anything beyond two days has none
    readonly property bool timed: length > 0 && length < 172800 && (player?.positionSupported ?? false)
    // Not announced by the player, so it is asked: just often enough to move the
    // train by one pixel, and every second while the time is shown.
    readonly property real at: timed ? Math.max(0, Math.min(length, player.position)) : 0
    Timer {
        running: root.playing && root.timed && root.visible && Sys.inView
        interval: root.mode === "wide" ? 1000 : Math.max(1000, Math.min(60000, 1000 * root.length / Math.max(1, root.width)))
        repeat: true; triggeredOnStart: true
        onTriggered: root.player.positionChanged()
    }
    onModeChanged: if (mode === "wide" && timed) player.positionChanged()

    expandable: true
    train: timed
    glyph: playing ? 0xF0387 : 0xF03E4
    label: player?.trackTitle || player?.identity || ""
    detail1: label
    detail2: [player?.trackArtist, timed ? clock(at) + " / " + clock(length) : ""].filter(Boolean).join(" · ")
    value: timed ? 100 * at / length : playing ? 100 : 0
    reserve: controls.width
    onClicked: b => { if (b === Qt.RightButton) player.next(); else player.togglePlaying() }
    function clock(s) {
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, r = String(Math.floor(s) % 60).padStart(2, "0")
        return h ? h + ":" + String(m).padStart(2, "0") + ":" + r : m + ":" + r
    }

    MouseArea {                         // the track
        y: 33; width: parent.width; height: parent.height - y
        enabled: root.mode === "wide" && root.timed && (root.player?.canSeek ?? false)
        visible: enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: m => { root.player.position = root.length * Math.max(0, Math.min(1, m.x / width)); root.player.positionChanged() }
    }
    Row {
        id: controls
        anchors { right: parent.right; rightMargin: 6 }
        y: 4
        opacity: root.mode === "wide" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Repeater {
            model: [
                { g: 0xF04AE, on: root.player?.canGoPrevious ?? false, f: () => root.player.previous() },
                { g: root.playing ? 0xF03E4 : 0xF040A, on: root.player?.canTogglePlaying ?? false, f: () => root.player.togglePlaying() },
                { g: 0xF04AD, on: root.player?.canGoNext ?? false, f: () => root.player.next() }
            ]
            Item {
                id: button
                required property var modelData
                width: 26; height: 28
                Rectangle {
                    anchors.centerIn: parent
                    width: 24; height: 24; radius: 12
                    color: Theme.platform
                    opacity: press.containsMouse && button.modelData.on ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }
                Text {
                    anchors.centerIn: parent
                    text: Theme.glyph(button.modelData.g)
                    color: button.modelData.on ? Theme.text : Theme.faint
                    font { family: Theme.glyphFont; pixelSize: 17 }
                }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: button.modelData.on ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (button.modelData.on) button.modelData.f()     // else nothing, not the gauge below either
                }
            }
        }
    }
}
