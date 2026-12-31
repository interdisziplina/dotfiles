# Birthdays: sound data, the right people in the calendar, nothing moves while pointing, a click opens the article
. "$(dirname "$0")/../lib.sh"; start
expect "every entry is whole" "" "$(js 'Birthdays.people.filter(p => !p.name || !p.sign || !/^\d{4}-\d\d-\d\d$/.test(p.born) || !Birthdays.lines.includes(p.line) || new Date(p.born + "T00:00:00Z").toISOString().slice(0, 10) !== p.born).map(p => p.name).join(" ")')"
expect "nobody twice" 0 "$(js 'Birthdays.people.length - new Set(Birthdays.people.map(p => p.name)).size')"
expect "a sign for each, no two alike in a field" "" "$(js 'const s = Birthdays.people.map(p => p.line + p.sign); s.filter((x, i) => s.indexOf(x) !== i).join(" ")')"
expect "oldest first" "Georg Cantor, Emil Artin, Otto Schreier" "$(js 'Birthdays.on(new Date(2027, 2, 3)).map(p => p.name).join(", ")')"
expect "links" "https://en.wikipedia.org/wiki/Kurt_G%C3%B6del" "$(js 'Birthdays.link(Birthdays.people.find(p => p.name === "Kurt Gödel"))')"
shown() { js 'const t = texts(calendar.face); Birthdays.people.filter(p => t.includes(p.name + ", " + p.born.slice(0, 4))).map(p => p.name).join(", ")'; }
js 'calendar.today = new Date(2027, 2, 14); calendar.visible = true' >/dev/null; sleep .6
expect "today's" "Albert Einstein" "$(shown)"; shot calendar.face birthdays-today >/dev/null
read -r X Y <<< "$(js 'calendar.anchor.rect.x + " " + calendar.anchor.rect.y')"; X=${X%.*}; Y=${Y%.*}
cell() { echo $((X + 48 + 34 * ($1 % 7))) $((Y + 84 + 29 * ($1 / 7))); }     # March 2027 starts on a Monday: the 1st is 0
tall=$(js calendar.implicitHeight)
mouse to $(cell 2) wait .5
expect "of the day pointed at" "Georg Cantor, Emil Artin, Otto Schreier" "$(shown)"; shot calendar.face birthdays-three >/dev/null
expect "nothing moved" "$tall" "$(js calendar.implicitHeight)"
line=$((Y + $(js 'Math.round(calendar.travel.y - 24 * calendar.places - 14)') + 20))
mouse to $((X + 150)) $line wait .3
expect "gone when the pointer leaves" "Albert Einstein" "$(shown)"
mouse to $(cell 2) wait .1 click wait .1 to $((X + 150)) $line wait .3
expect "a click on the day keeps them" "Georg Cantor, Emil Artin, Otto Schreier" "$(shown)"
mouse to $(cell 23) wait .3; expect "others are still shown while pointed at" "Joseph Liouville" "$(shown)"
mouse to $((X + 150)) $line wait .3; expect "then the kept ones again" "Georg Cantor, Emil Artin, Otto Schreier" "$(shown)"
mouse to $(cell 2) wait .1 click to $((X + 150)) $line wait .3; expect "a second click lets go" "Albert Einstein" "$(shown)"
expect "and the travel log is the week's again" "This week" "$(js calendar.travel.label)"
mouse to $(cell 10) wait .1 click wait .1 to $((X + 150)) $line wait .3
expect "a day without birthdays can be kept too" "10 " "$(js calendar.held) $(shown)"
expect "with its travel log" "Thu, 11 March" "$(js calendar.travel.label)"
mouse to $(cell 2) wait .1 click wait .1
mouse to $((X + 150)) $((line + 24)) wait .1 click wait .3
shot bar birthdays-bar >/dev/null; expect "a click opens the article" 1 "$(grep -c 'OPEN,https://en.wikipedia.org/wiki/Emil_Artin' "$RUN/log")"
expect "and closes the calendar" false "$(js calendar.visible)"
js 'calendar.visible = true' >/dev/null; sleep .4; expect "opened again: today's" "Albert Einstein" "$(shown)"
js 'calendar.offset = 1' >/dev/null; sleep .3; expect "another month: nobody until pointed at" "" "$(shown)"; shot calendar.face birthdays-april >/dev/null
js 'calendar.offset = 0; calendar.today = new Date(2027, 2, 11)' >/dev/null; sleep .3; expect "a day without" "" "$(shown)"
wide=$(js 'const m = calendar.face.width - 96; let bad = []; const t = Qt.createQmlObject("import QtQuick; TextMetrics { font { family: \"Inter Display\"; pixelSize: 12; weight: Font.Medium } }", calendar.face); for (const p of Birthdays.people) { t.text = p.name + ", 1234"; if (t.width > m) bad.push(p.name) } bad.join(" ")')
expect "all names fit" "" "$wide"
finish
