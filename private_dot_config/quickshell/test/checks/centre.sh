# Control centre: opening, asking first, theme
. "$(dirname "$0")/../lib.sh"; start
mouse to 1895 24 click; sleep .7; expect "the round sign opens it" true "$(js Modes.open)"
shot centre.t_sheet centre >/dev/null
mouse to 1895 24 click; sleep .6; expect "and closes it" false "$(js Modes.open)"
ipc centre timer 5 >/dev/null; expect "timer" 5 "$(js Modes.timerMinutes)"; ipc centre timer 0 >/dev/null
js 'Modes.screen = bar.screen; Modes.open = true' >/dev/null; sleep .7
js 'function f(i) { for (const c of i.children) { if (c.modelData?.t === "Log out") return c; const r = f(c); if (r) return r } return null }; Sys.tester = Object.assign({}, Sys.tester, { out: f(centre.contentItem) }); 1' >/dev/null
js 'Sys.tester.out.press()' >/dev/null; js 'Sys.tester.out.press()' >/dev/null
expect "log out asks first, even on a double click" "true 0" "$(js 'Sys.tester.out.sure') $(grep -ac LAUNCH "$RUN/log")"
sleep .6; js 'Sys.tester.out.press()' >/dev/null; sleep .2
expect "the second click does it" 1 "$(grep -a LAUNCH "$RUN/log" | grep -c exit)"
finish
