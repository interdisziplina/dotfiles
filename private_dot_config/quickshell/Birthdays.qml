pragma Singleton
// Birthdays of people from mathematics, computing, science and philosophy, for the calendar.
// They are data, in birthdays.json, sorted by day:
//   name, born   the day as in our calendar (Gregorian)
//   sign         what the person is known for, in a few characters; shown while there is no drawing
//   line         the field, see lines; each has a colour of its own
//   page, wiki   title of the Wikipedia article if it is not the name, and its language if not "en"
// The drawings are in signs.json, by name: shapes on a canvas 24 high and "width" wide. A shape has an SVG path d,
// fill and stroke ("line", the colour of the field, or "ink", the ground), the stroke's width, and alpha.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property var lines: ["maths", "logic", "computing", "science", "philosophy"]
    readonly property var people: JSON.parse(file.text() || "[]")
    readonly property var byDay: {      // "03-14" -> its people, the oldest first
        const o = {}
        for (const p of people) { const day = p.born.slice(5); if (!o[day]) o[day] = []; o[day].push(p) }
        return o
    }
    readonly property int most: Math.max(0, ...Object.values(byDay).map(l => l.length))      // on one day
    function on(date) { return byDay[Qt.formatDate(date, "MM-dd")] ?? [] }
    function colour(p) { return Feasts.colour(lines.indexOf(p.line)) }
    function link(p) { return "https://" + (p.wiki ?? "en") + ".wikipedia.org/wiki/" + encodeURIComponent((p.page ?? p.name).replace(/ /g, "_")) }

    readonly property var drawings: JSON.parse(art.text() || "{}")
    function drawing(p) { return drawings[p.name] ?? null }

    FileView { id: art; path: Quickshell.shellDir + "/signs.json"; blockLoading: true; watchChanges: true; onFileChanged: written.restart() }
    FileView { id: file; path: Quickshell.shellDir + "/birthdays.json"; blockLoading: true; watchChanges: true; onFileChanged: written.restart() }
    // Read once the writing is done: in the middle of it there is only half a file, and the news of the rest can get lost
    Timer { id: written; interval: 150; onTriggered: { art.reload(); file.reload() } }
}
