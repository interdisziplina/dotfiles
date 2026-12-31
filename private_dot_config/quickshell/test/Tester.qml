// Only in test copies: lets the scripts look inside and act.
//   js     evaluates an expression with the bar's singletons and the names below
//   shot   lets an item draw itself into a file, at twice the size
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property var bar: Sys.bars["LAPTOP"] ?? null
    readonly property var beamer: Sys.bars["BEAMER"] ?? null
    readonly property var launcher: Sys.tester.launcher
    readonly property var centre: Sys.tester.centre
    readonly property var calendar: bar?.t_calendar
    readonly property var gauges: bar?.t_gauges
    readonly property var carry: bar?.t_carry
    readonly property var use: [Sys, Modes, Notes, Apps, Places, Calc, Clips, Recorder, Travel, Theme, Lines, Displays, Sharing, Feasts, Birthdays]
    function station(n) { return bar.t_stations.itemAt(n - 1) }
    function at(item) { const p = item.mapToItem(null, 0, 0); return Math.round(p.x) + " " + Math.round(p.y) }
    // Middle of a window's icon, for the mouse
    function icon(title) {
        for (let i = 1; i <= 10; i++) for (const c of station(i).children) for (const k of c.children)
            if (k.modelData?.title === title) { const p = k.mapToItem(null, 10, 10); return Math.round(p.x) + " " + Math.round(p.y) }
        return ""
    }
    function texts(item) { let o = []; for (const c of item.children) { if (c.visible && c.text) o.push(c.text); o = o.concat(texts(c)) } return o }
    // The root of a window cannot draw itself, so everything in it moves into an item first
    Component { id: holder; Item { anchors.fill: parent } }
    function whole(win) {
        const c = win.contentItem
        if (!c.t_whole) { const all = [...c.children], h = holder.createObject(c); for (const x of all) x.parent = h; return h }
        return c
    }
    IpcHandler {
        target: "test"
        function js(code: string): string {
            const v = eval(code)
            return typeof v === "object" && v !== null ? JSON.stringify(v) : String(v)
        }
        function shot(code: string, file: string): void {
            let i = eval(code)
            if (i === root.bar || i === root.beamer) i = root.whole(i)
            i.grabToImage(r => r.saveToFile(file), Qt.size(2 * i.width, 2 * i.height))
        }
    }
}
