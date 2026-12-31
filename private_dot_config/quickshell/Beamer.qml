// What covers the beamer while its workspace is open on the laptop: a live copy of the
// laptop's screen, and for the change a still picture of the beamer itself. See Sharing.qml.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    readonly property var beamer: Quickshell.screens.find(s => s.name === Sharing.beam) ?? null
    screen: beamer
    visible: Sharing.phase !== "off" && beamer !== null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "metro-beamer"
    WlrLayershell.layer: WlrLayer.Overlay

    Item {
        id: copy
        anchors.fill: parent
        opacity: Sharing.shown && late.ready ? 1 : 0
        visible: Sharing.phase !== "off" && Sharing.phase !== "there" || opacity > 0
        layer.enabled: opacity < 1      // fades as one picture, not the black through it
        // Under the still picture it has to be there at once
        Behavior on opacity { enabled: !Sharing.still; NumberAnimation { duration: 260 } }
        Rectangle { anchors.fill: parent; color: "black" }      // beside it, if the shapes differ
        LateCopy {
            id: late
            anchors.fill: parent
            source: copy.visible ? Quickshell.screens.find(s => s.name === Sharing.lap) ?? null : null
            asleep: Sharing.aside || !Sharing.copying
            frozen: Sharing.frozen
        }
    }
    Binding { target: Sharing; property: "stalled"; value: Sharing.phase === "here" && late.stalled }
    ScreencopyView {
        id: still
        anchors.fill: parent
        property bool wanted: false     // until it has faded away; off and on again takes a new picture
        captureSource: wanted ? win.beamer : null
        opacity: Sharing.still && hasContent ? 1 : 0
        Behavior on opacity { enabled: !Sharing.still; NumberAnimation { duration: 300 } }
        onHasContentChanged: if (hasContent && Sharing.still) shutter.restart()
    }
    Connections { target: Sharing; function onStillChanged() { if (Sharing.still) { gone.stop(); still.wanted = false; still.wanted = true } else gone.restart() } }
    Timer { id: gone; interval: 400; onTriggered: still.wanted = false }
    Timer { id: shutter; interval: 80; onTriggered: Sharing.covered() }    // on screen by now
}
