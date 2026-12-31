pragma Singleton
// Birthdays of people from mathematics, computing, science and philosophy, for the calendar.
// They are data, in birthdays.json, sorted by day:
//   name, born   the day as in our calendar (Gregorian)
//   sign         what the person is known for, in a few characters
//   line         the field, see lines; each has a colour of its own
//   page, wiki   title of the Wikipedia article if it is not the name, and its language if not "en"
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
    function on(date) { return byDay[Qt.formatDate(date, "MM-dd")] ?? [] }
    function colour(p) { return Feasts.colour(lines.indexOf(p.line)) }
    function link(p) { return "https://" + (p.wiki ?? "en") + ".wikipedia.org/wiki/" + encodeURIComponent((p.page ?? p.name).replace(/ /g, "_")) }

    FileView { id: file; path: Quickshell.shellDir + "/birthdays.json"; blockLoading: true }
}
