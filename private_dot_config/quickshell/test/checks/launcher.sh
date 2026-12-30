# Launcher: results and sums
. "$(dirname "$0")/../lib.sh"; start
type() { js "launcher.t_input.text = '$1'" >/dev/null; sleep "${2:-.8}"; }
ipc launcher toggle; sleep .6
expect "opens, with the keyboard" "true true" "$(js 'launcher.open + " " + launcher.t_input.activeFocus')"
type "17*23" 1.2; expect "a sum" true "$(js 'JSON.stringify(launcher.results.map(e => e.name)).includes("391")')"
type "zzqqxx" ; expect "nonsense finds no app" 0 "$(js 'launcher.results.filter(e => !e.action).length')"
type "suspend"; type ""
ipc launcher toggle; sleep .5
expect "closes" false "$(js 'launcher.open')"
expect "nothing was started" 0 "$(grep -ac LAUNCH "$RUN/log")"
finish
