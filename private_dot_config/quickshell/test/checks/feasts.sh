# Holidays: the right days, and decorations that fit the gap and leave the bar as it is
. "$(dirname "$0")/../lib.sh"; start
on() { js "[$1].map(d => Feasts.on(...d) || '-').join(' ')"; }
expect "Christmas" "- christmas christmas -" "$(on '[2026,12,23],[2026,12,24],[2026,12,26],[2026,12,27]')"
expect "New Year" "- silvester newyear -" "$(on '[2026,12,30],[2026,12,31],[2027,1,1],[2027,1,2]')"
expect "Easter 2027, from Friday to Monday" "- easter easter easter easter -" "$(on '[2027,3,25],[2027,3,26],[2027,3,27],[2027,3,28],[2027,3,29],[2027,3,30]')"
expect "Easter Sundays" "2000-04-23 2008-03-23 2024-03-31 2025-04-20 2026-04-05 2038-04-25" \
    "$(js '[2000, 2008, 2024, 2025, 2026, 2038].map(y => new Date(Feasts.easter(y)).toISOString().slice(0, 10)).join(" ")')"
expect "What moves with Easter" "- carnival carnival carnival - ascension whitsun whitsun corpuschristi" \
    "$(on '[2027,2,3],[2027,2,4],[2027,2,8],[2027,2,9],[2027,2,10],[2027,5,6],[2027,5,16],[2027,5,17],[2027,5,27]')"
expect "Sundays" "mothersday harvest unity - advent advent advent advent -" \
    "$(on '[2027,5,9],[2026,10,4],[2027,10,3],[2027,11,21],[2027,11,28],[2027,12,5],[2027,12,12],[2027,12,19],[2027,12,20]')"
expect "St Nicholas and Christmas go before Advent" "nikolaus christmas advent" "$(on '[2026,12,6],[2028,12,24],[2028,12,3]')"
expect "Days that move, 2026" "documentfreedom sysadmin denkmal butterbrot ada weltspartag philosophy" \
    "$(on '[2026,3,25],[2026,7,31],[2027,9,12],[2026,9,25],[2026,10,13],[2026,10,30],[2026,11,19]')"
expect "Day 0x100, in a leap year too" "programmers programmers -" "$(on '[2026,9,13],[2028,9,12],[2028,9,13]')"
expect "Holidays first, then dates, then the days between in Carnival" "mothersday easter advent eday petrov carnival" \
    "$(on '[2030,5,12],[2027,3,28],[2029,12,9],[2027,2,7],[2031,9,26],[2027,2,6]')"
expect "which Sunday of Advent" "1 2 3 4" "$(js '[[11,28],[12,5],[12,12],[12,19]].map(d => Feasts.sundays(2027, ...d)).join(" ")')"
expect "every feast has its picture" "" \
    "$(js 'const a = {}; for (let i = 0; i < 3650; i++) { const d = new Date(Date.UTC(2026, 0, 1 + i)); a[Feasts.on(d.getUTCFullYear(), d.getUTCMonth() + 1, d.getUTCDate()) || "easter"] = 1 }; Object.keys(a).filter(n => !Feasts.names.includes(n)).join(" ")')"
js 'Sys.tester = Object.assign({}, Sys.tester, { tunnels: [...bar.contentItem.children].filter(c => c.wireY) }); 1' >/dev/null
# All visible decorations of the first tunnel; how far the outermost one sticks out of it
js 'const s = Sys.tester; s.hung = () => { const o = []; const f = i => { for (const c of i.children) { if (c.n !== undefined) { if (c.visible) o.push(c) } else f(c) } }; f(s.tunnels[0]); return o }; 1' >/dev/null
over() { js 'const t = Sys.tester.tunnels[0]; Math.max(0, ...Sys.tester.hung().map(c => Math.abs(c.x) - t.half)).toFixed(1)'; }
width=$(js 'bar.leftEnd')
for f in christmas silvester; do
    ipc feasts set $f >/dev/null; sleep .3; shot bar feast-$f >/dev/null
    expect "$f is seen" true "$(js 'Sys.tester.hung().length > 0')"; expect "within the gap" 0.0 "$(over)"
done
ipc feasts set newyear >/dev/null; sleep 2.6
expect "midnight opens the fireworks" true "$(js 'Sys.tester.hung().every(c => c.open === 1)')"; shot bar feast-newyear >/dev/null
ipc feasts set easter >/dev/null; sleep .3; shot bar feast-easter >/dev/null
expect "the tunnel is empty at Easter" 0 "$(js 'Sys.tester.hung().length')"
expect "the stations stay as wide" "$width" "$(js 'bar.leftEnd')"
expect "and a title" "" "$(js 'Object.keys(Feasts.motifs).filter(n => !Feasts.motifs[n].title).join(" ")')"
for f in $(js 'Object.keys(Feasts.motifs).join(" ")'); do
    ipc feasts set $f >/dev/null; sleep .1
    if [ "$(js Feasts.motif.place)" = station ]; then seen='bar.t_stations.itemAt(8).children[1].children.length > 0'; else seen='Sys.tester.hung().length > 0'; fi
    expect "$f" "true 0.0 $width" "$(js "$seen") $(over) $(js 'bar.leftEnd')"
done
win "$(printf 'A long title %.0s' $(seq 12))" "#30a050" 1; sleep .5
for f in christmas newyear; do ipc feasts set $f >/dev/null; sleep .3; shot bar feast-narrow-$f >/dev/null; expect "$f beside a long title" 0.0 "$(over)"; done
ipc feasts set mothersday >/dev/null; js 'calendar.visible = true' >/dev/null; sleep .5; tall=$(js calendar.height)
expect "the calendar names it" true "$(js 'texts(calendar.face).includes("Mother\u0027s Day")')"; shot calendar.face feast-calendar >/dev/null; shot bar feast-mothersday >/dev/null
ipc feasts set off >/dev/null; sleep .3; expect "and is as low as ever without one" "$([ "$(js Feasts.today)" ] && echo 0 || echo 44)" "$((tall - $(js calendar.implicitHeight)))"
js 'calendar.visible = false' >/dev/null
sleep .2; expect "off again" 0 "$(js 'Feasts.today === "" ? Sys.tester.hung().length : 0')"
finish
