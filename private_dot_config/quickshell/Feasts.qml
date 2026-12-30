pragma Singleton
// Which holiday it is, for the small decorations: lights and fireworks in Tunnel.qml,
// eggs in Station.qml, and little pictures (motifs.json) for all the others. The calendar names it.
// To see one on any other day:  qs ipc call feasts set easter
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string shown: ""           // set by hand, until the bar reloads
    // By the minute, so that it is right soon after a suspend; what follows changes once a day
    readonly property int day: 10000 * clock.date.getFullYear() + 100 * (clock.date.getMonth() + 1) + clock.date.getDate()
    readonly property string today: shown || on(Math.floor(day / 10000), Math.floor(day / 100) % 100, day % 100)
    readonly property var names: ["christmas", "silvester", "newyear", "easter"].concat(Object.keys(motifs))
    // The little pictures of all the other days. In motifs.json, by name:
    //   title  for the calendar
    //   place  hang (on a thread), wire (side by side on one), float, station (instead of its dot)
    //   step   from one to the next; size: width and height
    //   forms  pictures used in turn, each a list of shapes: d (an SVG path), fill, stroke, width, alpha.
    //          Colours are names, see role()
    readonly property var motifs: JSON.parse(file.text() || "{}")
    readonly property var motif: motifs[today] ?? null
    // How many Sundays of Advent have come; four when only shown by hand
    readonly property int advent: today !== "advent" ? 0 : shown ? 4 : sundays(Math.floor(day / 10000), Math.floor(day / 100) % 100, day % 100)

    // What the calendar says
    readonly property string title: advent > 0 ? ["First", "Second", "Third", "Fourth"][advent - 1] + " Sunday of Advent"
        : motif?.title ?? ({ christmas: "Christmas", silvester: "New Year's Eve", newyear: "New Year's Day", easter: "Easter" })[today] ?? ""

    // Weekday (0 is Sunday) of a date
    function weekday(year, month, d) { return new Date(Date.UTC(year, month - 1, d)).getUTCDay() }
    // The first Sunday of Advent, counted in days of November (27 to 33): the fourth is the last one before the 25th
    function firstAdvent(year) { return 33 - weekday(year, 12, 3) }

    function sundays(year, month, d) { return 1 + Math.floor((d + (month === 12 ? 30 : 0) - firstAdvent(year)) / 7) }

    // Holidays with a fixed date, written as month and day
    readonly property var fixed: ({
        106: "epiphany", 214: "valentine", 308: "womensday", 430: "walpurgis", 501: "mayday", 624: "midsummer",
        815: "assumption", 920: "childrensday", 1003: "unity", 1031: "halloween", 1101: "allsaints", 1111: "martin",
        1206: "nikolaus", 1224: "christmas", 1225: "christmas", 1226: "christmas", 1231: "silvester", 101: "newyear"
    })
    // And the days of mathematics, computers, science and other good things
    readonly property var nerdy: ({
        114: "logic", 115: "wikipedia", 128: "privacy", 207: "eday", 212: "darwin", 215: "eniac", 314: "pi", 331: "backup",
        404: "notfound", 412: "spaceflight", 414: "quantum", 425: "dna", 512: "womeninmaths", 516: "light", 520: "metrology",
        628: "tau", 630: "asteroids", 707: "chocolate", 720: "chess", 722: "piapprox", 825: "linux", 909: "firstbug",
        919: "pirate", 926: "petrov", 1014: "standards", 1016: "quaternions", 1021: "mind", 1022: "capslock", 1023: "mole",
        1027: "arkhipov", 1029: "arpanet", 1123: "fibonacci", 1209: "smallpox"
    })
    // If several fall on one day, the first found here wins: holidays before all others
    function on(year, month, d) {
        const after = Math.round((Date.UTC(year, month - 1, d) - easter(year)) / 86400000)
        if (after === -52 || after === -48 || after === -47) return "carnival"     // Thursday, Monday and Tuesday
        if (after >= -2 && after <= 1) return "easter"          // Good Friday to Easter Monday
        if (after === 39) return "ascension"
        if (after === 49 || after === 50) return "whitsun"
        if (after === 60) return "corpuschristi"
        const key = 100 * month + d, w = weekday(year, month, d)
        if (fixed[key]) return fixed[key]
        if (month === 5 && w === 0 && nth(d) === 2) return "mothersday"
        if (month === 10 && w === 0 && nth(d) === 1) return "harvest"
        const n = month === 11 ? d : month === 12 ? d + 30 : 0
        if (w === 0 && n >= firstAdvent(year) && n < 55) return "advent"
        if (nerdy[key]) return nerdy[key]
        if (Date.UTC(year, month - 1, d) - Date.UTC(year, 0, 0) === 256 * 86400000) return "programmers"    // the 256th day
        const last = d + 7 > new Date(Date.UTC(year, month, 0)).getUTCDate()    // the last such weekday of the month
        if (month === 3 && w === 3 && last) return "documentfreedom"
        if (month === 7 && w === 5 && last) return "sysadmin"
        if (month === 9 && w === 5 && last) return "butterbrot"
        if (month === 9 && w === 0 && nth(d) === 2) return "denkmal"
        if (month === 9 && w === 6 && nth(d) === 3) return "softwarefreedom"
        if (month === 10 && w === 2 && nth(d) === 2) return "ada"
        if (month === 10 && (d === 30 && w > 0 && w < 6 || d < 30 && d > 27 && w === 5)) return "weltspartag"   // the last working day before the 31st
        if (month === 11 && w === 4 && nth(d) === 3) return "philosophy"
        if (after > -52 && after < -47) return "carnival"       // the days between, if nothing else is on
        return ""
    }
    function nth(d) { return Math.ceil(d / 7) }     // the how manyth of its weekday in the month
    // Easter Sunday in the Gregorian calendar (Meeus, Jones, Butcher)
    function easter(year) {
        const f = Math.floor
        const a = year % 19, b = f(year / 100), c = year % 100
        const h = (19 * a + b - f(b / 4) - f((b - f((b + 8) / 25) + 1) / 3) + 15) % 30
        const l = (32 + 2 * (b % 4) + 2 * f(c / 4) - h - c % 4) % 7
        const m = f((a + 11 * h + 22 * l) / 451), n = h + l - 7 * m + 114
        return Date.UTC(year, f(n / 31) - 1, n % 31 + 1)
    }
    // The n-th of a set of colours that differ from their neighbours, in every palette.
    // A little lighter than the line, to be seen on the wallpaper too.
    function colour(n) { return Qt.tint(Theme.tint((0.12 + 0.382 * n) % 1, [Theme.lineB, Theme.amber, Theme.lineC][n % 3]), Qt.alpha(Theme.text, 0.25)) }

    // A colour by its name in motifs.json; a and b differ from one picture to the next
    function role(name, n) { return name === "a" ? colour(Math.abs(n)) : name === "b" ? colour(Math.abs(n) + 1) : Theme[name] }

    FileView { id: file; path: Quickshell.shellDir + "/motifs.json"; blockLoading: true }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    IpcHandler {
        target: "feasts"
        function set(name: string): string {
            if (name !== "off" && !root.names.includes(name)) return "unknown, try: " + root.names.join(" ") + " off"
            root.shown = name === "off" ? "" : name
            return root.today || "an ordinary day"
        }
    }
}
