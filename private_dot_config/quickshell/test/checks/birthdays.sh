# Birthdays: sound data, the right people in the calendar, nothing moves while pointing, a click opens the article
. "$(dirname "$0")/../lib.sh"; start
expect "every entry is whole" "" "$(js 'Birthdays.people.filter(p => !p.name || !p.sign || !/^\d{4}-\d\d-\d\d$/.test(p.born) || !Birthdays.lines.includes(p.line) || new Date(p.born + "T00:00:00Z").toISOString().slice(0, 10) !== p.born).map(p => p.name).join(" ")')"
expect "nobody twice" 0 "$(js 'Birthdays.people.length - new Set(Birthdays.people.map(p => p.name)).size')"
expect "a sign for each, no two alike in a field" "" "$(js 'const s = Birthdays.people.map(p => p.line + p.sign); s.filter((x, i) => s.indexOf(x) !== i).join(" ")')"
expect "a drawing for each, and none too wide" "" "$(js 'Birthdays.people.filter(p => { const d = Birthdays.drawing(p); return !d || !d.shapes.length || d.width > 44 }).map(p => p.name).join(" ")')"
expect "no drawing without a person" "" "$(js 'Object.keys(Birthdays.drawings).filter(n => !Birthdays.people.some(p => p.name === n)).join(" ")')"
expect "oldest first" "" "$(js 'Object.values(Birthdays.byDay).filter(l => l.some((p, i) => i && p.born < l[i - 1].born)).map(l => l[0].name).join(" ")')"
on() { js "Birthdays.on(new Date(2027, $1 - 1, $2)).map(p => p.name).join(\", \")"; }     # who it should be, from the data
three=$(on 3 3); expect "Cantor, Artin and Schreier share a day" 3 "$(grep -oE 'Georg Cantor|Emil Artin|Otto Schreier' <<< "$three" | wc -l)"
expect "links" "https://en.wikipedia.org/wiki/Kurt_G%C3%B6del" "$(js 'Birthdays.link(Birthdays.people.find(p => p.name === "Kurt Gödel"))')"
shown() { js 'const t = texts(calendar.face); Birthdays.people.filter(p => t.includes(p.name)).map(p => p.name).join(", ")'; }
js 'calendar.today = new Date(2027, 2, 14); calendar.visible = true' >/dev/null; sleep .6
pi=$(on 3 14); expect "Einstein's birthday" 1 "$(grep -c 'Albert Einstein' <<< "$pi")"
expect "today's" "$pi" "$(shown)"; shot calendar.face birthdays-today >/dev/null
read -r X Y <<< "$(js 'calendar.anchor.rect.x + " " + calendar.anchor.rect.y')"; X=${X%.*}; Y=${Y%.*}
cell() { echo $((X + 48 + 34 * ($1 % 7))) $((Y + 84 + 29 * ($1 / 7))); }     # March 2027 starts on a Monday: the 1st is 0
high() { js 'Math.round(calendar.face.height)'; }; full=$(js 'calendar.births.heightOf(calendar.places) - calendar.births.heightOf(calendar.born.length)')
low=$(high); mouse to $(cell 2) wait .5
expect "of the day pointed at" "$three" "$(shown)"; shot calendar.face birthdays-three >/dev/null
expect "pointing at days makes room for the fullest" $((low + full)) "$(high)"
mouse to $(cell 23) wait .1; expect "nothing moves from day to day" $((low + full)) "$(high)"; mouse to $(cell 2) wait .1
line=$((Y + $(js 'Math.round(calendar.births.y)') + 29))
mouse to $((X + 150)) $line wait .3
expect "gone when the pointer leaves" "$pi" "$(shown)"
sleep .4; expect "and as low as before" "$low" "$(high)"
mouse to $(cell 2) wait .1 click wait .1 to $((X + 150)) $line wait .3
expect "a click on the day keeps them" "$three" "$(shown)"
mouse to $(cell 23) wait .3; expect "others are still shown while pointed at" "$(on 3 24)" "$(shown)"
mouse to $((X + 150)) $line wait .3; expect "then the kept ones again" "$three" "$(shown)"
mouse to $(cell 2) wait .1 click to $((X + 150)) $line wait .3; expect "a second click lets go" "$pi" "$(shown)"
expect "and the travel log is the week's again" "This week" "$(js calendar.travel.label)"
free=$(js '[5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 16, 17, 18, 19, 20, 21, 22].find(d => !Birthdays.on(new Date(2027, 2, d)).length)')     # a day in March without birthdays
mouse to $(cell $((free - 1))) wait .1 click wait .1 to $((X + 150)) $line wait .3
expect "a day without birthdays can be kept too" "$((free - 1)) " "$(js calendar.held) $(shown)"
expect "with its travel log" "$(LC_ALL=C date -d "2027-03-$free" "+%a, %-d March")" "$(js calendar.travel.label)"
mouse to $(cell 2) wait .1 click wait .1
mouse to $((X + 150)) $((line + 42)) wait .1 click wait .3
shot bar birthdays-bar >/dev/null; expect "a click opens the article" 1 "$(grep -cF "OPEN,$(js 'Birthdays.link(Birthdays.on(new Date(2027, 2, 3))[1])')" "$RUN/log")"
expect "and closes the calendar" false "$(js calendar.visible)"
js 'calendar.visible = true' >/dev/null; sleep .4; expect "opened again: today's" "$pi" "$(shown)"
js 'calendar.offset = 1' >/dev/null; sleep .3; expect "another month: still today's" "$pi April" "$(shown) $(js calendar.travel.label)"; shot calendar.face birthdays-april >/dev/null
js 'calendar.offset = 0' >/dev/null; sleep .3; mouse to $(cell 2) wait .1 click wait .1 to $((X + 150)) $((Y + 25)) wait .3; js 'calendar.offset = 2' >/dev/null; sleep .3
expect "a day clicked stays too" "$three, Wed, 3 March" "$(shown), $(js calendar.travel.label)"
js 'calendar.offset = 0' >/dev/null; sleep .3; expect "and is marked again when back" 2 "$(js calendar.held)"
mouse to $(cell 2) wait .1 click wait .1 to $((X + 150)) $((Y + 25)) wait .3; expect "until clicked again" "$pi" "$(shown)"
js 'calendar.offset = 0; calendar.today = new Date(2027, 2, '$free')' >/dev/null; sleep .3; expect "a day without" "" "$(shown)"
wide=$(js 'const m = calendar.births.width - 30 - 68; let bad = []; const t = Qt.createQmlObject("import QtQuick; TextMetrics { font { family: \"Inter Display\"; pixelSize: 13; weight: Font.Medium } }", calendar.face); for (const p of Birthdays.people) { t.text = p.name; if (t.width > m) bad.push(p.name) } bad.join(" ")')
expect "all names fit" "" "$wide"
# New people and drawings show up by themselves: without a change to a QML file nothing else reloads
python3 - "$RUN/qs" "$free" <<'EOF'
import json, sys
for f in ("birthdays", "signs"):
    p = f"{sys.argv[1]}/{f}.json"; d = json.load(open(p))
    if f == "signs": d["Test Person"] = {"width": 24, "shapes": [{"d": "M0 0 H24", "stroke": "line", "width": 2}]}
    else: d.append({"name": "Test Person", "born": "1900-03-%02d" % int(sys.argv[2]), "sign": "T", "line": "maths"})
    json.dump(d, open(p, "w"))
EOF
sleep .8; expect "somebody new shows up at once" "Test Person" "$(shown)"; expect "with a drawing" 24 "$(js 'Birthdays.drawing({ name: "Test Person" })?.width')"
finish
