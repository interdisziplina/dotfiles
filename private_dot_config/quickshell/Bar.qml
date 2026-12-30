// The metro map. One flag-striped line runs across the screen: through the
// workspaces, up into a tunnel, down past the title, and into the gauges.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    // The corner hangs below the bar, in the gap that windows leave anyway
    property alias calendarOpen: calendar.visible
    implicitHeight: h + corner.width
    exclusiveZone: stowed ? 0 : h
    mask: Region {                      // the rest lets clicks through
        width: bar.width; height: bar.out ? bar.h : 0
        // the corner, in steps, as regions have no slanted edges
        Region { y: (bar.out ? bar.h : 0) + 0; width: Math.max(0, corner.reach - 0); height: 4 }
        Region { y: (bar.out ? bar.h : 0) + 4; width: Math.max(0, corner.reach - 4); height: 4 }
        Region { y: (bar.out ? bar.h : 0) + 8; width: Math.max(0, corner.reach - 8); height: 4 }
        Region { y: (bar.out ? bar.h : 0) + 12; width: Math.max(0, corner.reach - 12); height: 4 }
        Region { y: (bar.out ? bar.h : 0) + 16; width: Math.max(0, corner.reach - 16); height: 4 }
    }
    color: "transparent"
    WlrLayershell.namespace: "metro-bar"
    Component.onCompleted: Sys.bars = Object.assign({}, Sys.bars, { [screen.name]: bar })

    // ---- put away ----
    // Everything slides up together, until only the corner is left. The launcher and the
    // control centre hang on the line, so for them the bar comes out, over the windows.
    readonly property bool stowed: Modes.stowed.includes(screen.name)
    readonly property bool out: !stowed || Sys.launching === screen.name || Modes.open && Modes.screen?.name === screen.name || calendar.visible || Sharing.paused && Sharing.lap === screen.name
    property real shown: out ? 1 : 0
    Behavior on shown { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    contentItem.y: -h * (1 - shown)
    Corner {
        id: corner
        y: bar.h
        onClicked: { calendar.visible = false; Modes.stow(bar.screen.name) }
    }

    // Workspace shown on this screen, whether or not the screen is in use
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property int activeId: monitor?.activeWorkspace?.id ?? 1

    // ---- geometry: three islands with 45 degree edges ----
    // From left to right: leftEnd | freeL  midL [title] midR  freeR | rightStart
    // free: where the title may be; mid: where it is, animated
    readonly property real h: Theme.barHeight
    readonly property real leftEnd: stationRow.x + stationRow.width + 10
    readonly property real rightStart: right.x - 14
    // The middle island is as wide as the title needs, centred in the room
    // between its neighbours.
    readonly property real freeL: stationRow.x + stationsWidth(10) - stationRow.spacing + 2 * h
    // Settled width of the first n stops, including the gap after each
    function stationsWidth(n) {
        let w = 0
        for (let i = 0; i < Math.min(n, stations.count); i++) w += (stations.itemAt(i)?.finalWidth ?? 0) + stationRow.spacing
        return w
    }
    readonly property real freeR: rightStart - 2 * h + 10
    readonly property real wanted: Math.max(120, Math.min(freeR - freeL, metrics.advanceWidth + 40))
    readonly property real center: (freeL + freeR) / 2
    property real midL: center - wanted / 2
    property real midR: center + wanted / 2
    Behavior on midL { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on midR { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1; fillColor: Theme.panel
            PathPolyline { path: [Qt.point(0, 0), Qt.point(bar.leftEnd + bar.h, 0), Qt.point(bar.leftEnd, bar.h), Qt.point(0, bar.h), Qt.point(0, 0)] }
        }
        ShapePath {
            strokeWidth: -1; fillColor: Theme.panel
            PathPolyline { path: [Qt.point(bar.midL - bar.h, 0), Qt.point(bar.midR + bar.h, 0), Qt.point(bar.midR, bar.h), Qt.point(bar.midL, bar.h), Qt.point(bar.midL - bar.h, 0)] }
        }
        ShapePath {
            strokeWidth: -1; fillColor: Theme.panel
            PathPolyline { path: [Qt.point(bar.rightStart - bar.h, 0), Qt.point(bar.width, 0), Qt.point(bar.width, bar.h), Qt.point(bar.rightStart, bar.h), Qt.point(bar.rightStart - bar.h, 0)] }
        }
    }

    // ---- the line: three stripes, nested or side by side ----
    // t, s, l: heights in the tunnel, at the stations and under the title.
    // a to d: where it climbs and falls, always at 45 degrees.
    readonly property var route: {
        const t = Theme.tunnelY, s = Theme.stationY, l = Theme.lowY, up = s - t, down = l - t
        const a = leftEnd - 4, b = midL + 6, c = midR - 6, d = rightStart + 6
        return [Qt.point(-10, s), Qt.point(a, s), Qt.point(a + up, t),
                Qt.point(b - down, t), Qt.point(b, l), Qt.point(c, l), Qt.point(c + down, t),
                Qt.point(d - down, t), Qt.point(d, l), Qt.point(right.x, l)]
    }
    // Height of the track at x, so that branches can join it anywhere
    function trackYAt(x) {
        for (let i = 1; i < route.length; i++) {
            const a = route[i - 1], c = route[i]
            if (x <= c.x) return c.x === a.x ? c.y : a.y + (c.y - a.y) * (x - a.x) / (c.x - a.x)
        }
        return Theme.lowY
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1; fillColor: Theme.ink
            PathPolyline { path: Theme.band(bar.route, -5, 5) }
        }
        Ribbon { route: bar.route; toX: bar.width; lane: 0 }
        Ribbon { route: bar.route; toX: bar.width; lane: 1 }
        Ribbon { route: bar.route; toX: bar.width; lane: 2 }
    }

    // ---- holidays: what hangs from the line in the two tunnels ----
    Tunnel { from: bar.route[2].x; to: bar.route[3].x }
    Tunnel { from: bar.route[6].x; to: bar.route[7].x }

    // ---- left island: workspaces ----
    Repeater {                          // platforms, below the train
        model: 10
        Rectangle {
            required property int index
            readonly property Item st: stations.itemAt(index)
            // Only for stops with windows: at an empty one the train is the pill.
            opacity: (st?.count ?? 0) > 0 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 220 } }
            x: stationRow.x + (st?.x ?? 0); y: 8
            width: st?.width ?? 0; height: 32; radius: 16
            color: Theme.platform
            border { width: 1.5; color: st?.elsewhere ? Theme.lineC : Qt.alpha(Theme.tint((x + width / 2) / bar.width, Theme.ring), Theme.p.spectrum ? 0.6 : 1) }
        }
    }
    Rectangle {
        id: train
        property real head: 0           // right edge
        property real tail: 0           // left edge
        property int lastId: -1
        readonly property Item target: { stations.count; return stations.itemAt(bar.activeId - 1) }
        readonly property real targetL: stationRow.x + bar.stationsWidth(bar.activeId - 1)
        readonly property real targetR: targetL + (target?.finalWidth ?? 0)
        // The front edge leaves first and the back catches up, so it stretches.
        function depart() {
            if (!target) return
            const forward = targetL >= tail
            headAnim.duration = forward ? 200 : 380
            tailAnim.duration = forward ? 380 : 200
            head = targetR; tail = targetL
        }
        onTargetLChanged: Qt.callLater(depart)
        onTargetRChanged: Qt.callLater(depart)
        Behavior on head { NumberAnimation { id: headAnim; easing.type: Easing.OutCubic } }
        Behavior on tail { NumberAnimation { id: tailAnim; easing.type: Easing.OutCubic } }

        visible: target !== null
        x: tail; width: Math.max(0, head - tail)
        y: 8; height: 32; radius: 16
        border { width: 1.5; color: Theme.stop }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.tint(train.tail / bar.width, Theme.trainA) }
            GradientStop { position: 1; color: Theme.tint(train.head / bar.width, Theme.trainB) }
        }
    }
    Row {
        id: stationRow
        x: 12
        spacing: 9
        Repeater {
            id: stations
            model: 10
            Station {
                required property int index
                wsId: index + 1
                here: bar.activeId === wsId
                carry: cargo
                pos: (stationRow.x + x) / bar.width
            }
        }
    }

    Carry {                             // an icon being pulled to another workspace
        id: cargo
        z: 1
        stops: stations
        settled: bar.stationsWidth
        rowX: stationRow.x; rowGap: stationRow.spacing
    }

    // ---- middle island: focused window, or the wallpaper's description ----
    readonly property var focusedWin: {
        // activeToplevel is only known after the first focus change
        const t = Hyprland.activeToplevel ?? Hyprland.toplevels.values.find(t => t.wayland?.activated)
        return t && t.workspace?.id === activeId ? t : null
    }
    // On an empty workspace the title says what the wallpaper shows; image-essence is a
    // separate script that describes pictures
    readonly property bool emptyStation: (monitor?.activeWorkspace?.toplevels.values.length ?? 0) === 0
    property string wallpaper: ""
    onEmptyStationChanged: if (emptyStation) essence.running = true
    Process {
        id: essence
        running: bar.emptyStation
        command: ["sh", "-c", "w=$(hyprctl hyprpaper listactive | sed -n \"s/^$1: //p\" | head -n1); [ -n \"$w\" ] && image-essence \"$w\"", "sh", bar.screen.name]
        stdout: StdioCollector { onStreamFinished: bar.wallpaper = text.trim() }
    }
    readonly property string title: focusedWin
        // Drop leading status glyphs: terminal spinners would otherwise
        // repaint the bar many times a second.
        ? tidy(focusedWin.title.replace(/^[^\p{L}\p{N}\s]{1,2}\s+/u, ""))
        : emptyStation ? wallpaper : ""
    // "Page — Mozilla Firefox" -> "Page": the station already shows the icon
    function tidy(t) {
        DesktopEntries.applications.values.length     // re-run once the app list has loaded
        const name = DesktopEntries.heuristicLookup(focusedWin?.wayland?.appId ?? "")?.name
        const cut = Math.max(t.lastIndexOf(" — "), t.lastIndexOf(" - "))
        return name && cut > 0 && t.slice(cut).endsWith(name) ? t.slice(0, cut) : t
    }
    TextMetrics {
        id: metrics
        text: bar.title
        font { family: Theme.font; pixelSize: 15; weight: Font.Medium }
    }
    Item {
        x: bar.midL; width: bar.midR - bar.midL
        height: 34
        clip: true
        Text {
            // Too long for one line: two smaller ones, still above the track
            readonly property bool twoLines: metrics.advanceWidth + 40 > bar.freeR - bar.freeL
            anchors.horizontalCenter: parent.horizontalCenter
            width: bar.wanted - 24
            y: 1; height: 32
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: bar.title
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: twoLines ? 2 : 1
            lineHeightMode: Text.FixedHeight
            lineHeight: twoLines ? 15 : 20
            color: bar.focusedWin ? Theme.text : Theme.soft
            font { family: Theme.font; pixelSize: twoLines ? 13 : 15; weight: Font.Medium }
        }
    }

    // ---- right island: gauges, tray, date, terminus ----
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Row {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: 8
        height: bar.h

        GaugeRow {}

        Item {                          // tray
            visible: SystemTray.items.values.length > 0
            width: tray.width + 18; height: bar.h
            Track {}
            Row {
                id: tray
                x: 10; y: 8; spacing: 8
                Repeater {
                    model: SystemTray.items
                    IconImage {
                        id: item
                        required property var modelData
                        implicitSize: 17
                        source: modelData.icon
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: e => {
                                const i = item.modelData
                                if (e.button === Qt.MiddleButton) i.secondaryActivate()
                                else if (i.hasMenu && (e.button === Qt.RightButton || i.onlyMenu)) {
                                    const p = item.mapToItem(null, 0, bar.h)
                                    i.display(bar, p.x, p.y)
                                } else i.activate()
                            }
                        }
                    }
                }
            }
        }

        Item {                          // the date; the time only if you look for it
            id: dateStop
            width: dateRow.width + 20; height: bar.h
            Track {}
            Row {
                id: dateRow
                x: 10; y: 10; spacing: 8
                // Pointing at the terminus: what is running there, in the same place
                opacity: terminus.telling ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Text {
                    text: Qt.formatDateTime(clock.date, "yyyy-MM-dd")
                    color: Theme.soft
                    font { family: Theme.font; pixelSize: 12; weight: Font.Medium; features: { "tnum": 1 } }
                }
                Text {
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: dateArea.containsMouse ? Theme.text : Theme.faint
                    Behavior on color { ColorAnimation { duration: 200 } }
                    font { family: Theme.font; pixelSize: 12; features: { "tnum": 1 } }
                }
            }
            Text {
                anchors.horizontalCenter: dateRow.horizontalCenter
                y: 10
                text: Modes.summary; textFormat: Text.PlainText
                color: Theme.text
                opacity: terminus.telling ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
                font { family: Theme.font; pixelSize: 12; weight: Font.Medium; features: { "tnum": 1 } }
            }
            Rectangle {                 // something was missed
                x: dateRow.x + dateRow.width + 1; y: 8
                width: 6; height: 6; radius: 3
                color: Theme.tint(0.95, Theme.lineB)
                opacity: Notes.missed.length > 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 300 } }
            }
            MouseArea {
                id: dateArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: calendar.visible = !calendar.visible
            }
        }

        Terminus {
            id: terminus
            screen: bar.screen
            t: 0.97
        }
    }
    Calendar {
        id: calendar
        today: clock.date
        anchor { window: bar; rect.x: Math.min(bar.width - width - 8, right.x + dateStop.x + dateStop.width / 2 - width / 2); rect.y: bar.h + 8 }
    }
}
