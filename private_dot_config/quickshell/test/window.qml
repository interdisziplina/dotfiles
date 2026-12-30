// A plain window in one colour, for tests. A bright red one stands for what nobody may see.
import QtQuick
import Quickshell

FloatingWindow {
    title: Quickshell.env("TITLE") ?? "window"
    color: Quickshell.env("COLOUR") ?? "#334455"
    MouseArea { anchors.fill: parent; onClicked: e => console.log("CLICK", Math.round(e.x), Math.round(e.y)) }
}
