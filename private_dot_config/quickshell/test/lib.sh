# The test toolkit, for the checks and for ./bar. Everything happens in a nested Hyprland on a
# hidden workspace, with its own session bus and state; its laptop screen is called LAPTOP.
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); BAR=$(dirname "$HERE")
LOCAL=$HERE/local; RUN=$LOCAL/run; SHOTS=$LOCAL/shots; COPY=$LOCAL/copy; BASE=$LOCAL/base
REAL_SIG=${REAL_SIG-$HYPRLAND_INSTANCE_SIGNATURE}; REAL_WD=${REAL_WD-$WAYLAND_DISPLAY}; REAL_BUS=${REAL_BUS-$DBUS_SESSION_BUS_ADDRESS}
export REAL_SIG REAL_WD REAL_BUS
mkdir -p "$LOCAL" "$SHOTS"
die() { echo "$*" >&2; exit 1; }

# ---- the session ----
real() { export HYPRLAND_INSTANCE_SIGNATURE=$REAL_SIG WAYLAND_DISPLAY=$REAL_WD DBUS_SESSION_BUS_ADDRESS=$REAL_BUS; }
# From here on hyprctl, notify-send and the like mean the nested session. Ends the script
# rather than ever letting one of them reach the real one.
nested() {
    [ -s "$RUN/env" ] || die "No test session: start one with test/bar start"
    . "$RUN/env"; export DBUS_SESSION_BUS_ADDRESS=$(cat "$RUN/bus" 2>/dev/null)
    [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && [ "$HYPRLAND_INSTANCE_SIGNATURE" != "$REAL_SIG" ] && [ "$WAYLAND_DISPLAY" != "$REAL_WD" ] \
        && [ -n "$DBUS_SESSION_BUS_ADDRESS" ] && [ "$DBUS_SESSION_BUS_ADDRESS" != "$REAL_BUS" ] || die "This is not the test session"
}
stop() {
    local p
    for p in $(pgrep -f "Hyprland -c $RUN/hypr.lua|qs -p $RUN/|qs -p $HERE/|$HERE/(player|net).py"); do kill "$p" 2>/dev/null; done
    if [ -s "$RUN/env" ]; then ( . "$RUN/env"; [ "$WAYLAND_DISPLAY" != "$REAL_WD" ] && rm -rf "$XDG_RUNTIME_DIR/metro-clips-$WAYLAND_DISPLAY" ); fi
    sleep 0.5; rm -rf "$RUN"; real
}
# start [folder]: the copy made with "bar edit" if there is one, else the bar as it is installed
start() {
    stop
    local from=${1:-$BAR} i; [ -z "$1" ] && [ -d "$COPY" ] && from=$COPY
    echo "testing $from"
    mkdir -p "$RUN/qs"; tar -C "$from" --exclude=./test -c . | tar -C "$RUN/qs" -x
    printf "head\nhead\n" > "$RUN/net"
    cp "$HERE/Tester.qml" "$RUN/qs/"; python3 "$HERE/stubs.py" "$RUN" || die "The stubs in test/stubs.py no longer fit the code"
    cat > "$RUN/inner.sh" <<I
export XDG_STATE_HOME=$RUN/state XDG_DATA_HOME=$RUN/data XDG_VIDEOS_DIR=$RUN/videos _ZO_DATA_DIR=$RUN/zoxide PATH=/usr/bin
hyprctl output create headless LAPTOP
echo "export HYPRLAND_INSTANCE_SIGNATURE=\$HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY=\$WAYLAND_DISPLAY" > $RUN/env
sleep 0.7; exec dbus-run-session sh -c 'echo "\$DBUS_SESSION_BUS_ADDRESS" > $RUN/bus; exec qs -p $RUN/qs/shell.qml' > $RUN/log 2>&1
I
    cat > "$RUN/hypr.lua" <<L
hl.monitor({ output = "LAPTOP", mode = "1920x1080", position = "0x0", scale = 1 })
hl.monitor({ output = "BEAMER", mode = "${BEAMER:-1920x1080}", position = "auto", scale = 1 })
hl.monitor({ output = "WAYLAND-1", mode = "640x360", position = "0x4000", scale = 1 })
hl.workspace_rule({ workspace = "name:hidden", monitor = "WAYLAND-1", default = true })
hl.config({ misc = { disable_hyprland_logo = true, disable_splash_rendering = true, disable_watchdog_warning = true } })
hl.on("hyprland.start", function() hl.exec_cmd("bash $RUN/inner.sh") end)
L
    hyprctl dispatch "hl.dsp.exec_cmd('env -u HYPRLAND_INSTANCE_SIGNATURE Hyprland -c $RUN/hypr.lua > $RUN/hyprland.log 2>&1', { workspace = 'special:bartest silent' })" >/dev/null
    for i in $(seq 60); do sleep 0.3; grep -qs "Configuration Loaded" "$RUN/log" && break; done
    grep -qs "Configuration Loaded" "$RUN/log" || { tail -20 "$RUN/log" >&2; die "The bar did not start"; }
    nested; sleep 0.8; focus 1
    js 'Modes.stow("WAYLAND-1")' >/dev/null       # nobody looks at that one
}

# ---- doing things in it ----
hypr() { hyprctl dispatch "hl.dsp.$1" >/dev/null; }                 # hypr 'focus({ workspace = 3 })'
focus() { hypr 'focus({ monitor = "LAPTOP" })'; hypr "focus({ workspace = $1 })"; }
ipc() { qs -p "$RUN/qs/shell.qml" ipc call "$@"; }                  # ipc launcher toggle
js() { ipc test js "$1"; }                                          # js 'Sharing.phase', see Tester.qml
shot() { ipc test shot "$1" "$SHOTS/$2.png"; sleep 0.4; echo "$SHOTS/$2.png"; }     # shot 'bar' name
mouse() { python3 "$HERE/mouse.py" "$@"; }                          # mouse to 100 24 click
plug() { hyprctl output create headless BEAMER >/dev/null; sleep 1.2; }     # BEAMER=1280x800 before start for another size
unplug() { hyprctl output remove BEAMER >/dev/null; sleep "${1:-1.5}"; }
win() {                                                             # win title [colour] [workspace]
    [ -n "$3" ] && focus "$3"
    TITLE=$1 COLOUR=${2:-#334455} qs -p "$HERE/window.qml" >"$RUN/win-$1.log" 2>&1 &
    for _ in $(seq 20); do sleep 0.15; hyprctl clients -j | grep -q "\"title\": \"$1\"" && break; done; sleep 0.3
}
player() { python3 "$HERE/player.py" >"$RUN/player.log" 2>&1 & sleep 1; }   # LEN=microseconds player
net() { echo "$1 $2" > "$RUN/net.speed"; pgrep -f "$HERE/net.py" >/dev/null || { python3 "$HERE/net.py" "$RUN/net" "$(js Sys.netDevice)" & }; }  # MB/s down, up
record() {                                                          # record name [screen]
    wf-recorder -y -D -o "${2:-BEAMER}" -r 60 -c libx264 -p preset=ultrafast -p crf=12 -f "$LOCAL/$1.mkv" >/dev/null 2>&1 & REC=$!; sleep 0.9; }
recorded() { sleep 0.3; kill -INT "$REC" 2>/dev/null; wait "$REC" 2>/dev/null; }    # moving or resizing the screen ends it too
frames() { python3 "$HERE/frames.py" "$LOCAL/$1.mkv" "$2"; }        # frames name red | still | count
workspaces() { hyprctl clients -j | jq -r 'map(.title + ":" + (.workspace.id | tostring)) | sort | join(" ")'; }
screens() { hyprctl monitors -j | jq -r 'map(select(.name != "WAYLAND-1") | .name + ":" + .activeWorkspace.name) | join(" ")'; }
problems() { sed 's/\x1b\[[0-9;]*m//g' "$RUN/log" | grep -a "WARN\|ERROR" | grep -v "Quickshell was built against\|portal" | sort | uniq -c; }

# ---- checking ----
FAILED=0
expect() {                                                          # expect "what" wanted is
    if [ "$2" = "$3" ]; then echo "  ok    $1"; else echo "  WRONG $1: wanted '$2', is '$3'"; FAILED=1; fi; }
below() {                                                           # below "what" limit is
    if awk -v a="$3" -v b="$2" 'BEGIN { exit !(a != "" && a + 0 < b + 0) }'; then echo "  ok    $1 ($3)"; else echo "  WRONG $1: wanted less than $2, is '$3'"; FAILED=1; fi; }
finish() { local p; p=$(problems); [ -n "$p" ] && echo "  log:" && echo "$p"; stop; exit "$FAILED"; }
