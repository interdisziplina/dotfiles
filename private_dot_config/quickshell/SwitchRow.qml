// Switches (three by default) that share one width: the hovered one grows, the others shrink
// to their icons. Same behaviour as the gauges in the bar.
import QtQuick

Row {
    id: root
    property Item wide: null            // the expanded switch
    property Item candidate: null       // hovered, about to expand
    property int count: 3               // how many are in the row
    readonly property int iconCell: 48
    spacing: 7
    function modeOf(s) { return wide === null ? "normal" : wide === s ? "wide" : "icon" }
    function widthOf(s) {
        const room = width - spacing * (count - 1)
        return wide === null ? room / count : wide === s ? room - iconCell * (count - 1) : iconCell
    }
    function enter(s) { candidate = s; if (wide) wide = s; else dwell.restart() }
    function reset() { dwell.stop(); wide = null; candidate = null }

    HoverHandler { onHoveredChanged: if (hovered) leave.stop(); else { dwell.stop(); leave.restart() } }
    Timer { id: dwell; interval: 130; onTriggered: root.wide = root.candidate }
    Timer { id: leave; interval: 250; onTriggered: root.reset() }
}
