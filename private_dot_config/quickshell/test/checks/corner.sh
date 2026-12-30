# The corner that puts the bar away
. "$(dirname "$0")/../lib.sh"; start
win A "#30a050" 1
y() { hyprctl clients -j | jq '.[0].at[1]'; }
low=$(y); mouse to 14 62 click; sleep .5
expect "beside the triangle nothing happens" false "$(js 'bar.stowed')"
mouse to 4 52 click; sleep .8
expect "a click puts it away" "true 0" "$(js 'bar.stowed + " " + bar.shown')"
expect "windows get the room" $((low - 48)) "$(y)"
expect "gauges rest" false "$(js 'Sys.watched || Sharing.active || Displays.several')"
ipc launcher toggle; sleep .6
expect "it comes out for the launcher" 1 "$(js 'bar.shown')"
ipc launcher toggle; sleep .8
mouse to 2 2 click; sleep .8
expect "the corner brings it back" "false 1" "$(js 'bar.stowed + " " + bar.shown')"
finish
