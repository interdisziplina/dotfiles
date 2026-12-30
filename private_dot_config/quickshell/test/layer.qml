// A red popup over the windows, as other programs open them, for tests.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    screen: Quickshell.screens.find(s => s.name === "LAPTOP")
    implicitWidth: 720; implicitHeight: 580
    color: "red"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "some-popup"
    WlrLayershell.layer: WlrLayer.Overlay
}
