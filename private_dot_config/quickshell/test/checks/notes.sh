# Notifications: shown, quiet, and only harmless markup
. "$(dirname "$0")/../lib.sh"; start
notify-send -a Test "One" "plain <b>bold</b> <img src='http://127.0.0.1:9/x'> end"; sleep .6
expect "shown" "One" "$(js 'Notes.standing.map(e => e.summary).join()')"
expect "no picture in the text" false "$(js 'Notes.standing[0].body.includes("<img")')"
expect "bold stays" true "$(js 'Notes.standing[0].body.includes("<b>bold</b>")')"
shot 'bar' notes >/dev/null
ipc notes clear; sleep .6
ipc notes dnd >/dev/null; notify-send -a Test "Two"; sleep .5
expect "quiet: missed instead" "0 1" "$(js 'Notes.standing.length + " " + Notes.missed.length')"
notify-send -u critical -a Test "Three"; sleep .5
expect "urgent ones come through" "Three" "$(js 'Notes.standing.map(e => e.summary).join()')"
finish
