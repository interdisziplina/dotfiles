pragma Singleton
// The ticket machine: sums and conversions typed into the launcher.
//   17*23    20% of 85    5 km in mi    72 F in C    sqrt(2)    =anything
// qalc does the reckoning, started only when the text looks like a sum. It never
// goes online; exchange rates are as old as its files (qalc -e fetches new ones).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string sum: ""             // as handed to qalc; "" when the text is no sum
    property string answer: ""          // stays until the next one is ready
    property bool pending: false
    property bool wanted: false         // Enter came before the answer
    readonly property var entry: sum === "" ? null : ({
        action: true, sum: true, id: "sum", glyph: Theme.glyph(0xF00EC),
        name: answer || "…",
        genericName: "= " + sum.replace(/\*/g, "×").replace(/ to /g, " in ") + (/[€$£¥]|\b[A-Z]{3}\b/.test(answer) && ratesFrom ? " · rates of " + ratesFrom : ""),
        run: () => root.take()
    })

    // ---- is it a sum? ----
    // Strict on purpose: "7zip", "2026-12" and "c++" are searches. "=" in front settles it.
    // Order matters below: first tidy up, then translate into qalc's words, then decide.
    property bool dated: false          // reset by the launcher on opening
    function read(text) {               // the sum in qalc's words, or ""
        let t = text.trim().replace(/−/g, "-").replace(/×/g, "*").replace(/÷/g, "/")
        const forced = t.startsWith("=")
        t = t.replace(/^=\s*/, "").replace(/\s*=$/, "")
        t = t.replace(/(\s+(in|to|as|of|mod)|[\s+\-*\/^(.,])+$/i, "")     // still being typed
        if (t.length > 200 || /["'`;\\]|\b(command|load|export|plot|save)\b/i.test(t)) return ""
        // "5 in to cm" are inches, "5 km in mi" is a wish
        if (!/\sto\s/i.test(t)) t = t.replace(/\s+(in|as)\s+(?=[^\s\d]+$)/i, " to ")
        const converts = /^[^a-z]*\d.*\sto\s+\S+$/i.test(t)
        if (converts && /\sto\s+°?[CFK]$/i.test(t))
            t = t.replace(/(\d)\s*°?([cf])\b/gi, (all, d, u) => d + " °" + u.toUpperCase())
                 .replace(/\sto\s+°?([cfk])$/i, (all, u) => " to " + (/k/i.test(u) ? "K" : "°" + u.toUpperCase()))
        t = t.replace(/%\s*of\s+/gi, "% * ").replace(/\blog\(/gi, "ln(")
        // 1,000,000 is a million, 3,5 is three and a half; in max(3,5) the comma separates
        if (!/[a-z]\w*\(/i.test(t)) t = t.replace(/\b\d{1,3}(,\d{3})+\b/g, n => n.replace(/,/g, "")).replace(/(\d),(\d)/g, "$1.$2")
        if (forced) return t
        const date = /^\d{4}-\d\d?(-\d\d?)?$/.test(t)       // more likely part of a file name
        const plain = /^[\d\s.()+\-*\/^%!]+$/.test(t) && /\d\s*(!|%?\)*\s*[+\-*\/^]+\s*\(*\s*[\d.(])|\)\s*\(/.test(t)
        const worded = /(^|[^a-z])(sqrt|cbrt|sin|cos|tan|asin|acos|atan|ln|log2|log10|exp|abs|round|floor|ceil|min|max|gcd|lcm)\(.*\d/i.test(t)
        const units = /^[(\-.€$£¥]*(0x[\da-f]+|\d[\d.]*(e[+\-]?\d+)?)\s*[a-z°µ%²³\/€$£¥]*\)?\s*([*\/+^]|\s-\s)\s*[(\-.€$£¥]*\d/i.test(t) || /^\d[\d.]*\s*(\*\s*)?(pi|e)\b/i.test(t) || /^\d+\s+mod\s+\d/i.test(t)
        return !date && (plain || worded || converts || units) ? t : ""
    }
    property string carried: ""         // an answer put back into the field, to go on from
    function carry() { carried = answer; return answer }
    // Called with the search field at every letter
    function ask(text) {
        if (text === carried && text !== "") return     // nothing added yet: the answer stays
        const s = read(text)
        if (s === sum) return
        if (s === "" || sum === "") answer = ""
        sum = s; wanted = false
        pending = s !== ""
        if (pending) soon.restart(); else soon.stop()
        if (pending && !dated) { dated = true; mine.reload() }      // qalc -e may have run meanwhile
    }

    // ---- the answer ----
    Timer { id: soon; interval: 50; onTriggered: if (!qalc.running) { qalc.sum = root.sum; qalc.running = true } }   // else once that one is done
    Process {
        id: qalc
        property string sum: ""
        // Its own settings folder, as qalc writes its settings back after every run
        environment: ({ XDG_CONFIG_HOME: Apps.stateDir + "/metro-calc" })
        command: ["qalc", "-t", "-m", "1000", "-set", "decimal comma off", "-set", "currency conversion off",
                  // "-mi": plain miles, not miles and yards and inches
                  " " + sum.replace(/ to (?!(hex|bin|oct|dec|duo|roman|base|fraction|factors|optimal|mixed|utc|time)\w*$)(?=[^\s\-+]+$)/i, " to -")]
        stdout: StdioCollector { id: out }
        onExited: code => {
            if (sum !== root.sum) { if (root.sum !== "") soon.restart(); return }   // typed on meanwhile
            const a = out.text.trim().replace(/−/g, "-").replace(/^"(.*)"$/, "$1")
            const bare = s => s.replace(/\s/g, "")
            const lost = / to /.test(sum) && a.includes("·") && !/[·*]/.test(sum.split(" to ").pop())   // no such unit
            root.pending = false
            if (code !== 0 || a === "" || a.includes("\n") || a.length > 60 || lost || bare(a) === bare(sum)) { root.sum = ""; root.answer = ""; return }
            root.answer = a
            if (root.wanted) root.take()
        }
    }
    // Enter: copy the answer, or as soon as there is one
    function take() {
        if (pending) { wanted = true; return }
        if (answer === "") return
        Clips.copy("wl-copy -- " + Apps.quote(answer))
        Notes.post({ app: "Launcher", glyph: entry.glyph, summary: answer.replace(/</g, "&lt;"), body: "Copied", total: 3, through: false })
    }

    // ---- how old the exchange rates are ----
    readonly property string home: Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share"
    readonly property string ratesFrom: day(mine.text()) || day(theirs.text())
    function day(xml) { return xml.match(/time=['"](\d{4}-\d\d-\d\d)/)?.[1] ?? "" }
    FileView { id: mine; path: root.home + "/qalculate/eurofxref-daily.xml"; printErrors: false }
    FileView { id: theirs; path: "/usr/share/qalculate/eurofxref-daily.xml"; printErrors: false }
}
