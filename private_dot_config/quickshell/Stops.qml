// The launcher's list of stops: apps, files and folders, or (with a passenger)
// the apps to open one of those with.
import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: root
    required property var board         // the Launcher
    property var results: []
    property int rows: board.maxRows
    property int selected: 0
    property bool current: true         // the list in use, not the one sliding away
    property var passenger: null

    onResultsChanged: if (selected >= results.length) selected = Math.max(0, results.length - 1)

    anchors { top: parent.top; bottom: parent.bottom }
    width: parent.width
    visible: opacity > 0
    clip: opacity < 1                   // the board may be shorter than the list leaving it
    enabled: current

    Repeater {
        model: root.rows
        Item {
            id: stop
            required property int index
            readonly property var entry: root.results[index] ?? null
            readonly property bool place: entry?.place ?? false
            readonly property bool drawn: place || (entry?.action ?? false)    // a glyph, no icon
            readonly property bool here: root.selected === index
            readonly property var window: entry && !drawn && !root.passenger ? Apps.windowOf(entry) : null
            readonly property var app: place ? Places.usual(entry) : null
            readonly property color fg: here ? Theme.onTrainAt(root.board.lineT(y + height / 2)) : Theme.text
            visible: entry !== null
            y: root.board.firstRow + index * root.board.rowHeight
            width: root.width; height: root.board.rowHeight

            Rectangle {
                x: root.board.trackX - 5 - root.x; anchors.verticalCenter: parent.verticalCenter    // stays on the line
                width: 10; height: 10; radius: 5
                color: Theme.stop
                border { width: 2; color: Theme.ink }
            }
            IconImage {
                x: 54; anchors.verticalCenter: parent.verticalCenter
                implicitSize: 24
                source: stop.entry && !stop.drawn ? Sys.iconFor([stop.entry.icon, stop.entry.id]) : ""
                asynchronous: true
            }
            ClippingRectangle {     // a copied picture
                id: photo
                readonly property string file: stop.entry?.picture ? Clips.thumbs[stop.entry.id] ?? "" : ""
                visible: file !== "" && picture.status === Image.Ready
                x: 50; anchors.verticalCenter: parent.verticalCenter
                width: 32; height: 28; radius: 6
                color: "transparent"
                Image {
                    id: picture
                    anchors.fill: parent
                    source: photo.file
                    sourceSize.height: 112
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true; cache: false
                }
            }
            Text {                  // files and folders in the colour of the line
                visible: stop.drawn && !photo.visible
                x: 54; width: 24; anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                text: stop.place ? Places.glyphOf(stop.entry) : stop.entry?.glyph ?? ""
                color: stop.here ? stop.fg : Theme.tint(root.board.lineT(stop.y + stop.height / 2), Theme.lineB)
                font { family: Theme.glyphFont; pixelSize: 22 }
            }
            Text {
                id: name
                x: 90; anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, stop.entry?.clip ? Math.min(stop.entry.genericName ? 250 : 999, origin.x - x - 12) : 250); elide: stop.place ? Text.ElideMiddle : Text.ElideRight
                text: stop.entry?.name ?? ""; textFormat: Text.PlainText
                color: stop.fg
                font { family: Theme.font; pixelSize: 15; weight: stop.here ? Font.DemiBold : Font.Medium }
            }
            Text {
                x: name.x + Math.min(name.width, name.contentWidth) + 10; anchors.baseline: name.baseline
                width: Math.max(0, (platform.visible ? platform.x : origin.visible ? origin.x : change.visible ? change.x : stop.width - 26) - x - 10)
                elide: stop.place ? Text.ElideMiddle : Text.ElideRight
                text: {
                    if (stop.place) return stop.entry.where
                    let g = stop.entry?.genericName ?? ""
                    if (root.passenger && stop.entry) {
                        const twin = root.results.some(e => e !== stop.entry && e.name === stop.entry.name)
                        if (stop.entry.action) return g
                        if (twin) g = stop.entry.id.split(".").pop()    // Files and Files
                        if (Places.usual(root.passenger)?.id === stop.entry.id) return twin ? g + ", usual" : "usual"
                    }
                    return g === stop.entry?.name ? "" : g
                }
                textFormat: Text.PlainText
                color: stop.here ? stop.fg : Theme.soft; opacity: stop.here ? 0.75 : 1
                font { family: Theme.font; pixelSize: 12 }
            }
            Item {                  // the app something was copied from; its name when selected
                id: origin
                readonly property string app: stop.entry?.app ?? ""
                property real shown: stop.here ? 1 : 0
                Behavior on shown { enabled: root.board.open; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                visible: app !== ""
                anchors { right: parent.right; rightMargin: 26; verticalCenter: parent.verticalCenter }
                width: app === "" ? 0 : 20 + (from.width + 8) * shown; height: 20
                clip: true
                Text {
                    id: from
                    anchors { right: badge.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    width: Math.min(implicitWidth, 120); elide: Text.ElideRight
                    text: stop.entry?.appName ?? ""; textFormat: Text.PlainText
                    opacity: 0.75 * origin.shown
                    color: stop.fg
                    font { family: Theme.font; pixelSize: 12 }
                }
                IconImage {
                    id: badge
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    implicitSize: 20
                    source: origin.app ? Sys.iconFor([origin.app]) : ""
                    asynchronous: true
                }
            }
            Rectangle {             // already open: on which workspace
                id: platform
                visible: stop.window !== null
                anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                width: Math.max(24, label.implicitWidth + 14); height: 22; radius: 11
                color: stop.here ? "transparent" : Theme.platform
                border { width: 1.5; color: stop.here ? stop.fg : Theme.ring }
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: (stop.window?.workspace?.id ?? 0) > 0 ? stop.window.workspace.id : "•"
                    color: stop.here ? stop.fg : Theme.soft
                    font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
                }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onPositionChanged: m => {       // only real movement, not the list changing under the pointer
                    const p = mapToItem(null, m.x, m.y), old = root.board.pointer
                    root.board.pointer = p
                    if (old && (Math.abs(old.x - p.x) > 0.5 || Math.abs(old.y - p.y) > 0.5)) root.selected = stop.index
                }
                onClicked: m => {
                    root.selected = stop.index
                    if (m.button === Qt.RightButton) { if (stop.place) root.board.change(); return }
                    root.board.accept(m.button === Qt.MiddleButton || (m.modifiers & (Qt.ShiftModifier | Qt.ControlModifier)))
                }
            }
            Item {                  // the app it would open with; click to change
                id: change
                readonly property bool wanted: stop.place && stop.here && stop.app !== null
                property real shown: wanted ? 1 : 0
                Behavior on shown { enabled: root.board.open; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                visible: stop.place && shown > 0
                opacity: shown
                clip: true
                anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                width: (via.width + 36) * shown; height: 24
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: Qt.alpha(stop.fg, area.containsMouse ? 0.18 : 0)
                    border { width: 1.5; color: stop.fg }
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                Text {
                    id: via
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 110); elide: Text.ElideRight
                    text: stop.app?.name ?? ""; textFormat: Text.PlainText
                    color: stop.fg
                    font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
                }
                Text {
                    x: via.x + via.width + 8; anchors.verticalCenter: parent.verticalCenter
                    text: "›"
                    color: stop.fg
                    font { family: Theme.font; pixelSize: 15; weight: Font.Bold }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.selected = stop.index; root.board.change() }
                }
            }
        }
    }
}
