# Workspaces: clicks, dragging icons, and that the bar's width does not flicker
. "$(dirname "$0")/../lib.sh"; start
for t in A B C; do win $t "#30a050" 2; done; win D "#a05030" 4; focus 2
mouse to $(js 'icon("D")') click; sleep .5
expect "a click goes to the window" "LAPTOP:4" "$(screens)"
focus 2; sleep .5
mouse to $(js 'icon("A")') down drag 300 28 wait 1.5 up & sleep 1.2
n=$(js 'carry.over'); expect "carried over an empty stop" true "$(js 'carry.held && carry.over > 0')"
expect "which is marked, not widened" "true 12" "$(js "station($n).guest + ' ' + station($n).finalWidth")"
wait $!; sleep .9
expect "dropped there" "A:$n B:2 C:2 D:4" "$(workspaces)"
expect "without following it" "LAPTOP:2" "$(screens)"
mouse to $(js 'icon("B")') down drag 300 400 up; sleep .8
expect "let go elsewhere, it stays" "A:$n B:2 C:2 D:4" "$(workspaces)"
# D is alone on 4: its station closes while another opens, so the island must keep its width
js 'Sys.tester = Object.assign({}, Sys.tester, { w: [] }); bar.leftEndChanged.connect(() => Sys.tester.w.push(bar.leftEnd))' >/dev/null
mouse to $(js 'icon("D")') down drag 330 28 up; sleep .9
expect "D moved" true "$([ "$(workspaces)" != "A:$n B:2 C:2 D:4" ] && echo true)"
below "steady width while it does" 3 "$(js 'const w = Sys.tester.w; w.length ? (Math.max(...w) - Math.min(...w)).toFixed(1) : 0')"
expect "nothing left in the air" null "$(js 'carry.w')"
finish
