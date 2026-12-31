#!/usr/bin/python3 -I
"""Turns a copy of the bar into one that is safe to test, and opens it up for Tester.qml.
Each text has to be there exactly once; if the code has changed, adapt it here."""
import sys
run = sys.argv[1]; bad = 0
def stub(f, a, b):
    global bad
    p = f"{run}/qs/{f}"; s = open(p).read()
    if s.count(a) != 1: print(f"{f}: found {s.count(a)} times: {a!r}", file=sys.stderr); bad = 1; return
    open(p, "w").write(s.replace(a, b))

# Nothing real is started, locked, played or tinted; "LAUNCH …" in the log says what would have been
stub("Sys.qml", 'Hyprland.dispatch("hl.dsp.exec_cmd(" + JSON.stringify(cmd) + ")")', 'console.log("LAUNCH", cmd)')
stub("Modes.qml", 'Quickshell.execDetached(["loginctl"', 'console.log(["LOCK"')
stub("Modes.qml", 'Quickshell.execDetached(["pw-play"', 'console.log(["PLAY"')
stub("Modes.qml", '"hyprsunset", "-t", String(saved.warmth)]', '"sleep", "1000"]')
stub("Calendar.qml", "grabFocus: true", "grabFocus: false")
stub("Calendar.qml", 'Quickshell.execDetached(["xdg-open"', 'console.log(["OPEN"')
# Made-up network counters (net in lib.sh)
stub("Sys.qml", '"/proc/net/dev"', f'"{run}/net"')
# The virtual screens; WAYLAND-1 is the hidden window of the session itself
stub("Displays.qml", 'builtin: "eDP"', 'builtin: "LAPTOP"')
stub("Displays.qml", 'm.name !== "FALLBACK"', 'm.name !== "FALLBACK" && m.name !== "WAYLAND-1"')
stub("Displays.qml", "interval: 20000", "interval: 4000")
# Ways in
stub("Sys.qml", "    property var bars: ({}) ", "    property var tester: ({})\n    property var bars: ({}) ")
stub("Bar.qml", "    // ---- put away ----", "    property alias t_calendar: calendar\n    property alias t_gauges: t_row\n    property alias t_carry: cargo\n    property alias t_stations: stations\n    // ---- put away ----")
stub("Bar.qml", "        GaugeRow {}", "        GaugeRow { id: t_row }")
stub("Launcher.qml", "    visible: open || board.shown > 0", "    Component.onCompleted: Sys.tester = Object.assign({}, Sys.tester, { launcher: win })\n    property alias t_board: board\n    property alias t_input: input\n    visible: open || board.shown > 0")
stub("Centre.qml", "    visible: Modes.open || sheet.shown > 0", "    Component.onCompleted: Sys.tester = Object.assign({}, Sys.tester, { centre: win })\n    property alias t_sheet: sheet\n    visible: Modes.open || sheet.shown > 0")
stub("shell.qml", "    Centre {}\n", "    Centre {}\n    Tester {}\n")
sys.exit(bad)
