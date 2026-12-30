// The icon of a window (w, a Hyprland toplevel), or a lettered roundel if it has none.
import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: root
    property var w: null
    readonly property string appId: w?.wayland?.appId ?? ""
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

    IconImage {
        anchors.fill: parent
        visible: root.source !== ""
        source: root.source
        asynchronous: true
    }
    Rectangle {
        anchors.fill: parent
        visible: root.source === ""
        radius: 10; color: Theme.lineB
        Text {
            anchors.centerIn: parent
            text: (root.appId || "?").split(".").pop().charAt(0).toUpperCase()
            textFormat: Text.PlainText
            color: Theme.ink
            font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
        }
    }
}
