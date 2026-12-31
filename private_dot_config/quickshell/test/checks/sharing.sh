# One workspace shared with a beamer, and that the audience never sees anything else.
# "private" is bright red, so no frame of the beamer may have any red in it.
. "$(dirname "$0")/../lib.sh"; start
clean() { expect "$2: nothing private" 0.0 "$(frames "$1" red)"; below "$2: the picture stays the same" 1.5 "$(frames "$1" still)"; }
plug; win private red 5; win talk "#30a050" 8
ipc sharing toggle >/dev/null; sleep 2.3
expect "shared, open on the laptop" "here LAPTOP:8 BEAMER:beamer" "$(js Sharing.phase) $(screens)"
# First the laptop itself, to know that the check sees red at all
record control LAPTOP; focus 5; sleep 1; focus 8; sleep 2; recorded
expect "the check would notice" true "$(awk -v r="$(frames control red)" 'BEGIN { print (r > 500 ? "true" : "false") }')"
record go; for _ in 1 2; do focus 5; sleep 1.5; focus 8; sleep 2.2; done; recorded; clean go "back and forth"
record quick; for _ in 1 2 3; do focus 5; sleep .3; focus 8; sleep .35; done; sleep 2.5; recorded; clean quick "in a hurry"
# Gone again the very moment the copy starts to fade away, and back at once
js '(() => { const f = () => { if (Sharing.phase !== "entering") return; Sharing.phaseChanged.disconnect(f); Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = 5 })"]) }; Sharing.phaseChanged.connect(f) })()' >/dev/null
record fade; focus 5; sleep .3; focus 8; sleep .8; focus 8; sleep 2.2; recorded; clean fade "while the copy fades"
record over; ipc launcher toggle; sleep .5; expect "launcher freezes it" true "$(js Sharing.paused)"; ipc launcher toggle; sleep .8
ipc centre toggle; sleep .6; ipc centre toggle; sleep .8; js 'calendar.visible = true' >/dev/null; sleep .4; js 'calendar.visible = false' >/dev/null; sleep .8
qs -p "$HERE/layer.qml" >/dev/null 2>&1 & l=$!; sleep .9; expect "so do foreign popups" true "$(js Sharing.paused)"; kill $l; sleep .9
notify-send -u critical -a Chat "Private"; sleep .6; expect "app messages are held back" 0 "$(js 'Notes.standing.length')"
expect "and it goes on afterwards" false "$(js Sharing.frozen)"; recorded; clean over "with things open"
focus 5; sleep 1.5; expect "left, it lives on the beamer" "there LAPTOP:5 BEAMER:8" "$(js Sharing.phase) $(screens)"
focus 8; sleep .06; focus 5; sleep 2.6; expect "a change of mind counts" "LAPTOP:5 BEAMER:8" "$(screens)"
mouse by 5000 0; expect "the mouse stays on the laptop" true "$([ "$(hyprctl cursorpos | cut -d, -f1)" -lt 1920 ] && echo true)"
unplug 2; expect "unplugged" off "$(js Sharing.phase)"; plug; sleep 2.5; expect "a loose cable: goes on" 8 "$(js Sharing.ws)"
focus 5; sleep 2; ipc sharing toggle >/dev/null; sleep 1.5; expect "ended from another workspace" "off 0" "$(js Sharing.phase) $(js Sharing.ws)"
finish
