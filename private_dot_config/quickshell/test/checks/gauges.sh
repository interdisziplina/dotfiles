# Gauges: a made-up player and a big download
. "$(dirname "$0")/../lib.sh"; start
player; expect "the player shows" "Trans Europa Express, Piece 1" "$(js 'Sys.player.trackTitle')"
js 'Sys.player.next()' >/dev/null; sleep .5; expect "next" "Trans Europa Express, Piece 2" "$(js 'Sys.player.trackTitle')"
js 'Sys.player.togglePlaying()' >/dev/null; sleep .4; expect "pause" false "$(js 'Sys.player.isPlaying')"
if [ -n "$(js Sys.netDevice)" ]; then
    net 0 0; sleep 5; expect "no rush" "" "$(js Sys.rush)"
    net 40 0; for _ in $(seq 24); do sleep 1; [ -n "$(js Sys.rush)" ] && break; done
    expect "a big download shows" down "$(js Sys.rush)"
else echo "  skip  no network device"; fi
pkill -f "$HERE/player.py"; sleep .5; expect "player gone" null "$(js 'Sys.player ?? null')"
finish
