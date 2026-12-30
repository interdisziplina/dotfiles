// What hangs in a tunnel, the gap between two islands, on some holidays (see Feasts.qml):
// fairy lights at Christmas, sparklers on New Year's Eve, which open into fireworks at midnight.
// On the other feasts little pictures (Motif.qml). All of it is placed from the middle of the gap
// and shrinks towards the ends, so it makes room smoothly when the title grows. A gap is never
// wider than half the screen. Nothing moves by itself, but for that one midnight.
import QtQuick

Item {
    id: root
    // The level part of the line
    required property real from
    required property real to
    readonly property real half: Math.max(0, (to - from) / 2)
    x: (from + to) / 2                  // the children count from the middle
    height: Theme.barHeight

    // ---- Christmas ----
    // Height of the wire, which hangs in bows from the line
    function wireY(x) { return Theme.tunnelY + 4 + 9 * Math.abs(Math.cos(Math.PI * x / 60)) * Math.min(1, Math.max(0, root.half - Math.abs(x)) / 20) }
    Loader {
        active: Feasts.today === "christmas"
        sourceComponent: Item {
            Wire { tunnel: root }
            Repeater {
                model: 2 * Math.ceil(root.Screen.width / 80) + 1
                Item {
                    required property int index
                    readonly property int n: index % 2 ? (index + 1) / 2 : -index / 2       // 0, 1, -1, 2, -2 …
                    x: 20 * n; y: root.wireY(x) + 2.5
                    scale: Math.max(0, Math.min(1, (root.half - Math.abs(x)) / 12))
                    visible: scale > 0
                    readonly property color light: Feasts.colour(index)
                    Rectangle { x: -6; y: -6; width: 12; height: 12; radius: 6; color: Qt.alpha(parent.light, 0.22) }
                    Rectangle { x: -2.5; y: -3; width: 5; height: 6; radius: 2.5; color: parent.light }
                }
            }
        }
    }

    // ---- the little pictures of other days ----
    Loader {
        active: Feasts.motif !== null && Feasts.motif.place !== "station"
        sourceComponent: Item {
            id: row
            readonly property string place: Feasts.motif?.place ?? ""
            readonly property int step: Feasts.motif?.step ?? 50
            Wire { visible: row.place === "wire"; tunnel: root }
            Repeater {
                model: 2 * Math.ceil(root.Screen.width / 4 / row.step) + 1
                Item {
                    id: hung
                    required property int index
                    readonly property int n: index % 2 ? (index + 1) / 2 : -index / 2
                    readonly property real hangs: row.place === "wire" ? root.wireY(x) : n % 2 ? 16 : 21
                    x: row.step * n; y: Theme.tunnelY + 4
                    scale: Math.max(0, Math.min(1, (root.half - Math.abs(x)) / 16))
                    visible: scale > 0
                    Rectangle {
                        visible: row.place === "hang"
                        x: -0.5; width: 1; height: hung.hangs - hung.y
                        color: Qt.alpha(Theme.soft, 0.6)
                    }
                    Motif { n: hung.n; x: -width / 2; y: hung.hangs - hung.y }
                }
            }
        }
    }

    // ---- New Year ----
    Loader {
        active: Feasts.today === "silvester" || Feasts.today === "newyear"
        sourceComponent: Item {
            Repeater {
                model: 2 * Math.ceil(root.Screen.width / 208) + 1
                Item {
                    id: burst
                    required property int index
                    readonly property int n: index % 2 ? (index + 1) / 2 : -index / 2
                    x: 52 * n; y: n % 2 ? 24 : 30
                    scale: Math.max(0, Math.min(1, (root.half - Math.abs(x)) / 24))
                    visible: scale > 0
                    // 0: a sparkler, 1: fireworks, one after the other
                    property real open: Feasts.today === "newyear" ? 1 : 0
                    Behavior on open {
                        SequentialAnimation {
                            PauseAnimation { duration: 140 * Math.min(burst.index, 12) }
                            NumberAnimation { duration: 900; easing.type: Easing.OutCubic }
                        }
                    }
                    readonly property real size: (n % 2 ? 0.8 : 1) * (6 + 8 * open)
                    Repeater {
                        model: 10
                        Item {
                            required property int index
                            rotation: 36 * index
                            readonly property real reach: burst.size * (index % 2 ? 0.7 : 1)
                            Rectangle {
                                x: parent.reach * 0.4; y: -0.6; width: parent.reach * 0.6; height: 1.2; radius: 0.6
                                color: Feasts.colour(burst.index + parent.index % 2)
                            }
                            Rectangle {     // the spark at its end
                                x: parent.reach - 1; y: -1; width: 2; height: 2; radius: 1
                                color: Theme.text; opacity: burst.open
                            }
                        }
                    }
                }
            }
        }
    }
}
