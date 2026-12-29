// One workspace. Occupied: a platform with its windows' icons. Empty: a tick.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

Item {
    id: root
    required property int wsId
    property real pos: 0                // 0..1 along the bar
    property bool here: false           // the train is in this station

    // null as long as nothing is on it: Hyprland creates workspaces when needed
    readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
    readonly property var windows: ws ? ws.toplevels.values : []
    readonly property bool open: windows.length > 0 || here
    readonly property int maxIcons: 5
    readonly property bool elsewhere: !here && (ws?.active ?? false)  // shown on another monitor

    // Where the width is heading. The train aims for this, not for the animated
    // width, so that it moves in one sweep instead of chasing a moving target.
    readonly property real finalWidth: open ? row.implicitWidth + 18 : 12
    width: finalWidth
    height: Theme.barHeight
    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    function go() { Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })") }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.go()
    }

    // empty stop
    Rectangle {
        opacity: root.open ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        anchors.centerIn: parent
        width: 6; height: 6; radius: 3
        color: Theme.stop
        border { width: 1; color: Theme.ink }
    }

    // icons sit above the train (which Bar.qml draws between platform and icons)
    Row {
        id: row
        opacity: root.open ? 1 : 0      // an empty stop's number fades in as the train arrives
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.InOutQuad } }
        anchors.centerIn: parent
        spacing: 5

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.wsId
            color: root.here ? Theme.onTrainAt(root.pos) : Theme.soft
            font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
        }
        Repeater {
            model: ScriptModel { values: root.windows.slice(0, root.maxIcons) }
            Item {
                id: win
                required property var modelData
                readonly property string appId: modelData.wayland?.appId ?? ""
                readonly property var entry: {
                    DesktopEntries.applications.values.length   // re-run once the app list has loaded
                    return DesktopEntries.heuristicLookup(appId)
                }
                readonly property string source: {
                    // Some launchers match but carry no icon, so try the id itself too
                    for (const name of [entry?.icon, appId, appId.toLowerCase(), appId.split(".").pop().toLowerCase()]) {
                        const path = name ? Quickshell.iconPath(name, true) : ""
                        if (path) return path
                    }
                    return ""
                }
                width: 20; height: 20
                anchors.verticalCenter: parent.verticalCenter
                scale: area.containsMouse ? 1.2 : 1
                Behavior on scale { NumberAnimation { duration: 120 } }

                IconImage {
                    anchors.fill: parent
                    visible: win.source !== ""
                    source: win.source
                    asynchronous: true
                }
                Rectangle {             // no icon found: a lettered roundel
                    anchors.fill: parent
                    visible: win.source === ""
                    radius: 10; color: Theme.lineB
                    Text {
                        anchors.centerIn: parent
                        text: (win.appId || "?").split(".").pop().charAt(0).toUpperCase()
                        color: Theme.ink
                        font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
                    }
                }
                Rectangle {
                    visible: win.modelData.urgent
                    anchors { right: parent.right; top: parent.top; margins: -2 }
                    width: 8; height: 8; radius: 4; color: Theme.amber
                    border { width: 1; color: Theme.ink }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: e => {
                        if (e.button === Qt.MiddleButton) win.modelData.wayland?.close()
                        else Sys.focusWindow(win.modelData)
                    }
                }
            }
        }
        Text {
            visible: root.windows.length > root.maxIcons
            anchors.verticalCenter: parent.verticalCenter
            text: "+" + (root.windows.length - root.maxIcons)
            color: root.here ? Theme.onTrainAt(root.pos) : Theme.soft
            font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
        }
    }
}
