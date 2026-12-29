#!/usr/bin/sh
# Run by wl-paste --watch for every copy (see Clips.qml): puts it into the history
# in $1, a folder in memory.
umask 077
cd "$1" || exit
# Nobody says who copied, so take the window in use right now, unless it was the
# launcher (Clips.copy leaves a note): then it is whoever it was the first time.
if [ -e own ]; then rm -f own; app=; own=1; else app=$(hyprctl activewindow -j | jq -r '.class // empty' | tr -d '\t\n'); own=; fi
# Take what is handed over, though it is fetched again below in the best format:
# wl-copy serves one request after the other and would wait for this one forever.
timeout 5 cat > /dev/null
# Nor may an app that never answers block the rest. Into a file, as the app would hold
# a pipe open even after the time is up.
fetch() { timeout 5 wl-paste "$@" > new; }
trap 'rm -f new' EXIT
# On starting, wl-paste reports what is on the clipboard already. That may have been
# copied while the history was paused, so leave it out.
[ -e first ] && { rm -f first; exit; }
[ -e paused ] && exit
[ "$CLIPBOARD_STATE" = data ] || exit       # nothing there, or marked as a password
types=$(timeout 5 wl-paste --list-types)
case $types in *passwordManagerHint*) exit ;; esac
latest() { cliphist -db-path db list 2>/dev/null | head -n 1 | cut -f 1; }
store() {                                   # and note in apps: id, checksum, app
    before=$(latest)
    cliphist -db-path db -max-items 200 store < new
    id=$(latest)
    [ "$id" = "$before" ] && return         # too big for cliphist
    sum=$(sha256sum < new | cut -d ' ' -f 1)
    [ "$own" ] && app=$(grep -F "	$sum	" apps 2>/dev/null | head -n 1 | cut -f 3)
    { printf '%s\t%s\t%s\n' "$id" "$sum" "$app"; grep -vF "	$sum	" apps 2>/dev/null | head -n 250; } > apps.new
    mv apps.new apps
}

# Browsers offer HTML along with a picture, file managers text along with files:
# keep what can be pasted best.
if printf '%s' "$types" | grep -qx text/uri-list && fetch -n -t text/uri-list && head -c 7 new | grep -q '^file://'; then
    store
elif text=$(printf '%s\n' "$types" | grep -ixE -m1 'text/plain; ?charset="?utf-?8"?' \
         || printf '%s\n' "$types" | grep -xE -m1 'UTF8_STRING' \
         || printf '%s\n' "$types" | grep -E -m1 '^(text/plain|STRING|TEXT)'); then
    # Plain text/plain may come in an old encoding without proper umlauts, so UTF-8
    # is asked for by name, and whatever still is not UTF-8 is taken for Latin-1.
    fetch -n -t "$text" || exit
    iconv -f UTF-8 -t UTF-8 new > /dev/null 2>&1 || { iconv -f WINDOWS-1252 -t UTF-8 new > utf8; mv utf8 new; }
    # A single character is x in Vim, or the symbol picker (\X: also an emoji of several parts)
    LC_ALL=C.UTF-8 grep -Pzq '\A\X?\n?\z' new || store
elif printf '%s' "$types" | grep -q '^image/'; then
    type=$(printf '%s\n' "$types" | grep -x image/png || printf '%s\n' "$types" | grep -m1 '^image/')
    fetch -t "$type" && store
fi

# Many big pictures: keep the ten latest
if [ "$(stat -c %s db 2>/dev/null || echo 0)" -gt 300000000 ]; then
    cliphist -db-path db list | grep -F '[[ binary data' | tail -n +11 | cliphist -db-path db delete
fi
