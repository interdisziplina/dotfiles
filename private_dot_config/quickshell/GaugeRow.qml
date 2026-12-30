// The gauges. The total width never changes: the hovered one takes the room
// the others give up, so nothing else in the bar has to move.
import QtQuick
import Quickshell

Item {
    id: root
    property Item wide: null            // the expanded gauge
    property Item candidate: null       // hovered, about to expand
    readonly property int iconCell: 28
    readonly property var gauges: [media, net, cpu, mem, disk, vol, light, bat].filter(g => g !== media || Sys.player !== null)
    readonly property int total: gauges.reduce((sum, g) => sum + g.cell, 0)

    width: total
    height: Theme.barHeight

    function modeOf(g) { return wide === null ? "normal" : wide === g ? "wide" : "icon" }
    function widthOf(g) {
        return wide === null ? g.cell : wide === g ? total - iconCell * (gauges.length - 1) : iconCell
    }
    // The first takes a moment, so that passing by opens nothing; then they follow at once
    function look(g) { candidate = g; if (wide) wide = g; else dwell.restart() }
    onGaugesChanged: if ((wide ?? candidate) && !gauges.includes(wide ?? candidate)) { dwell.stop(); reset() }     // the player has quit
    function reset() { wide = null; candidate = null }

    // Volume and brightness have nothing more to say, so they neither open nor close anything.
    component G: Gauge {
        // rough place along the bar, for palettes that change along it
        readonly property real pos: 0.66 + 0.21 * root.gauges.indexOf(this) / Math.max(1, root.gauges.length - 1)
        mode: root.modeOf(this)
        modeWidth: root.widthOf(this)
        onHovered: if (expandable) root.look(this)
    }
    HoverHandler {
        id: hover
        onHoveredChanged: if (hovered) leave.stop(); else { dwell.stop(); leave.restart() }
    }
    Timer { id: dwell; interval: 130; onTriggered: root.wide = root.candidate }
    Timer { id: leave; interval: 250; onTriggered: root.reset() }

    // Detail figures are only collected while they are on screen.
    Binding { target: Sys; property: "detail"; value: root.wide === net ? "net" : root.wide === cpu ? "cpu" : root.wide === mem ? "mem" : root.wide === disk ? "disk" : "" }

    Row {
        Player {
            id: media
            readonly property real pos: 0.66
            visible: Sys.player !== null
            cell: 110
            mode: root.modeOf(this); modeWidth: root.widthOf(this)
            line: Theme.tint(pos, Theme.lineB)
            onHovered: root.look(this)
        }
        G {
            id: net
            expandable: true
            // A big download or upload takes the place of the signal while it lasts
            property string rush: ""
            property real filled: rush ? 100 * Math.min(1, Sys.rushRate / Sys.rushTop) : Sys.signalPercent
            Behavior on filled { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            Connections { target: Sys; function onRushChanged() { change.restart() } }
            SequentialAnimation {
                id: change
                NumberAnimation { target: net; property: "veil"; to: 0; duration: 140 }
                ScriptAction { script: net.rush = Sys.rush }
                NumberAnimation { target: net; property: "veil"; to: 1; duration: 200 }
            }
            glyph: rush === "down" ? 0xF01DA : rush === "up" ? 0xF0552 : Sys.wired ? 0xF0200 : Sys.online ? 0xF05A9 : 0xF05AA
            label: rush ? Sys.shortRate(Sys.rushRate) : Sys.online ? Sys.signalPercent + "%" : "off"
            value: filled
            detail1: Sys.netName
            detail2: Sys.online ? "↓ " + Sys.rate(Sys.rxRate) + "   ↑ " + Sys.rate(Sys.txRate) + "   " + Sys.ip : "Click to connect"
            line: Sys.online ? Theme.tint(pos, Theme.lineA) : Theme.red
            onClicked: Sys.launch("kitty nmtui")
        }
        G {
            id: cpu
            expandable: true
            glyph: 0xF04C5; label: Sys.cpu + "%"; value: Sys.cpu
            detail1: Sys.cpu + "% · " + Sys.temp + " °C"
            detail2: "up " + Sys.uptime + " · load " + Sys.load
            line: Sys.cpu > 85 ? Theme.red : Theme.tint(pos, Theme.lineB)
            onClicked: Sys.launch("kitty btop")
        }
        G {
            id: mem
            expandable: true
            glyph: 0xF035B; label: Sys.mem + "%"; value: Sys.mem
            detail1: Sys.gib(Sys.memUsedK) + " of " + Sys.gib(Sys.memTotalK) + " GiB"
            detail2: Sys.gib(Sys.memFreeK) + " free · " + Sys.gib(Sys.memCachedK) + " cached" + (Sys.hungry ? " · " + Sys.hungry + " " + Sys.gib(Sys.hungryK) : "")
            line: Sys.mem > 90 ? Theme.red : Theme.tint(pos, Theme.lineC)
            onClicked: Sys.launch("kitty btop")
        }
        G {
            id: disk
            expandable: true
            glyph: 0xF02CA; label: Sys.disk + "%"; value: Sys.disk
            detail1: Sys.gib(Sys.diskFreeK) + " GiB free"
            detail2: "of " + Sys.gib(Sys.diskTotalK) + " GiB on /"
            line: Sys.disk > 92 ? Theme.red : Theme.tint(pos, Theme.lineB)
            onClicked: Sys.launch("nemo")
        }
        G {
            id: vol
            glyph: Sys.muted ? 0xF0581 : 0xF057E
            label: Sys.muted ? "–" : Sys.volume + "%"
            value: Sys.muted ? 0 : Sys.volume
            line: Theme.tint(pos, Theme.lineA)
            onClicked: b => b === Qt.RightButton ? Sys.toggleMute() : Sys.launch("pavucontrol")
            onScrolled: up => Sys.stepVolume(up)
        }
        G {
            id: light
            glyph: 0xF00DF; label: Sys.brightness + "%"; value: Sys.brightness
            line: Theme.tint(pos, Theme.lineB)
            onScrolled: up => Sys.stepBrightness(up)
        }
        G {
            id: bat
            expandable: true
            glyph: Sys.plugged ? 0xF0084 : 0xF0079
            label: Sys.battery + "%"; value: Sys.battery
            detail1: Sys.battery + "% · " + Sys.batteryTime
            detail2: Sys.batteryInfo
            accent: Sys.batteryKnown && !Sys.plugged && Sys.battery <= 30 ? Theme.amber : "transparent"
            alarm: Sys.batteryKnown && !Sys.plugged && Sys.battery <= 15
            line: Sys.plugged ? Theme.tint(pos, Theme.lineA) : Sys.battery <= 15 ? Theme.red : Sys.battery <= 30 ? Theme.amber : Theme.tint(pos, Theme.lineC)
        }
    }
}
