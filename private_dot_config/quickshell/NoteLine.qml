// The branch line: leaves the bar under the terminus and runs down the right
// edge, with one stop per notification.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    screen: Notes.screen ?? Quickshell.screens[0]
    visible: Notes.popups.length > 0
    anchors { top: true; right: true }
    exclusionMode: ExclusionMode.Ignore     // follows the bar by itself, see lead
    implicitWidth: 384; implicitHeight: 1000 + Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "metro-notes"
    // Urgent ones may cover fullscreen windows, ordinary ones do not.
    WlrLayershell.layer: Notes.critical ? WlrLayer.Overlay : WlrLayer.Top
    // While the control centre is open here, the cards queue up below it.
    readonly property real offset: Modes.open && Modes.screen?.name === screen?.name ? Modes.bottom : 0
    // Everything begins at the lower edge of the bar, or of the screen when it is put away.
    readonly property real lead: Theme.barHeight * (Sys.bars[screen?.name]?.shown ?? 1)
    mask: Region { y: win.lead + win.offset; width: win.width; height: line.extent - win.offset }   // the rest lets clicks through

    Item {
        id: line
        y: win.lead
        width: parent.width; height: 1000
        clip: true                      // cards come out from below the bar
        readonly property int gap: 10
        readonly property var shown: Notes.standing.slice(0, Notes.maxShown)
        readonly property real extent: shown.reduce((y, e) => y + e.h + gap, win.offset + gap) + (more.count > 0 ? 30 : 0)
        // Where a card belongs: below all before it. Leaving ones already give up their room.
        function slotOf(e) {
            let y = win.offset + gap
            for (const x of Notes.popups) {
                if (x === e) break
                if (!x.leaving) y += x.h + gap
            }
            return y
        }

        Rectangle { x: win.width - 25; y: win.offset; width: 4; height: line.gap; color: Notes.lineColor }
        Repeater {
            model: ScriptModel { values: Notes.popups }
            NoteCard {
                width: win.width
                rank: e.leaving ? 0 : Math.max(0, Notes.standing.indexOf(e))
                slot: line.slotOf(e)
            }
        }
        Item {
            id: more
            readonly property int count: Math.max(0, Notes.standing.length - Notes.maxShown)
            x: 0; width: win.width; height: 24
            y: line.extent - 30
            opacity: count > 0 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
            Rectangle {
                x: win.width - 29; y: 6; width: 12; height: 12; radius: 6
                color: Theme.stop; border { width: 2.5; color: Theme.ink }
            }
            Rectangle {
                anchors { right: parent.right; rightMargin: 44 }
                width: moreText.implicitWidth + 24; height: 24; radius: 12
                color: Theme.panel; border { width: 1; color: Theme.ring }
                Text {
                    id: moreText
                    anchors.centerIn: parent
                    text: "+" + more.count + " more"
                    color: Theme.soft
                    font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
                }
            }
        }
    }
}
