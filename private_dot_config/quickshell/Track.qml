// Plain track with a stop at its start, under the tray and the date.
import QtQuick

Rectangle {
    y: Theme.lowY - 2; width: parent.width; height: 4
    color: Theme.platform
    Rectangle {
        x: -4; y: -2; width: 8; height: 8; radius: 4
        color: Theme.stop
        border { width: 2; color: Theme.ink }
    }
}
