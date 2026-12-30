# A second monitor: the four arrangements, the trial, remembering, unplugging
. "$(dirname "$0")/../lib.sh"; start
d() { ipc displays set "$1" >/dev/null; sleep "${2:-2}"; }
expect "one screen" false "$(js Displays.several)"; plug
expect "extended at first" extend "$(js Displays.mode)"
d mirror; expect "mirror" mirror "$(js Displays.mode)"
d laptop 2.6; expect "laptop only" laptop "$(js Displays.mode)"
d extend; expect "extend" extend "$(js Displays.mode)"
d external; expect "external, on trial" "external BEAMER" "$(js Displays.mode) $(js Displays.trial)"
sleep 4.5; expect "comes back by itself" extend "$(js Displays.mode)"
d external; js 'Displays.keep()' >/dev/null; sleep 4.5; expect "unless kept" external "$(js Displays.mode)"
unplug 2.5; expect "unplugged, the laptop is back" 1 "$(hyprctl monitors -j | jq '[.[] | select(.name == "LAPTOP")] | length')"
plug; sleep 1.5; expect "remembered" external "$(js Displays.mode)"
for p in $(pgrep -f "qs -p $RUN/qs/shell.qml"); do kill "$p"; done; sleep .5; unplug 2.5
expect "even without the bar the laptop comes back" 1 "$(hyprctl monitors -j | jq '[.[] | select(.name == "LAPTOP")] | length')"
finish
