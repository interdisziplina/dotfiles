# Working on the metro bar

A Quickshell desktop for Hyprland, in daily use. **Read `README.md` first**: ideas, files,
commands, stored state, pitfalls and recipes are there and not repeated here. The header
comment of each file explains that file.

This folder is live. Saving a changed file reloads the running bar at once.

## Ground rules

- **Try changes in a copy**, in the nested session (below). Install them only when they work.
- **Never in tests:** lock the screen, grab the keyboard, switch the user's workspace, start
  real apps, or touch their real session bus, clipboard, recent files or notes. Use made-up data.
- **Never screenshot the desktop.** Let an item draw itself with `grabToImage`. The root of a
  window cannot be grabbed, an item in it can. Recording a virtual screen of the nested session is fine.
- **Stop only processes you started**, by PID or by the path of the copy, never `pkill qs`.
- **`settings.json` holds the chosen palette.** Do not overwrite or commit it.
- **Commit or push only when asked.** The files are managed by chezmoi and the repository is
  **public**: `chezmoi re-add` (`chezmoi add` for new files), look through the diff for personal
  details, then commit in `chezmoi source-path`. Plain messages, no attribution lines.
- **Say plainly what was not tested**, real monitors and real apps above all.
- A change of behaviour, files or commands belongs in `README.md` too.

## Taste

- New things fit the metro idea: lines, stations, platforms, trains.
- Motion is one clean sweep towards the final size. No popping, no flicker in the bar's width,
  nothing laid "just on top". Hover reveals detail while the neighbours make room.
- Quiet while working: no prominent clock, no countdowns. Dates are ISO only.
- Asleep when idle: events, no fast polling, nothing redrawn for nobody.
- Colours only from `Theme`. Playful, short wording; what cannot be undone asks "Really?".
- Intended, not a bug: the brightness slider goes down to 0 %.

## Changing and testing

`test/bar` does it all in a nested Hyprland on a hidden workspace, with its own session bus and
state. Nothing real is started, locked or played there (`test/stubs.py`).

```sh
test/bar edit                   # a copy to work in: test/local/copy
test/bar check                  # all checks on the copy (about 3 minutes), or: check stations corner
test/bar start                  # a session to play with; "stop" ends it
test/bar do js 'Sharing.phase'  # look inside: any expression with the bar's singletons
test/bar do shot bar name       # an item draws itself into test/local/shots/name.png
test/bar do mouse to 100 24 click
test/bar do problems            # warnings in its log
test/bar diff                   # what the copy changes
test/bar install                # into place, new files first; then deletes the copy
```

- `test/lib.sh` has all the commands (`win`, `plug`, `unplug`, `record`, `frames`, `player`, `net` …),
  `test/Tester.qml` the names that `js` and `shot` know. Without a copy, the installed bar is tested.
- Checks: `stations`, `corner`, `launcher`, `notes`, `gauges`, `centre`, `displays`, `sharing`, `feasts`, `birthdays`.
  Run the ones a change can touch while working, and all before installing.
- Only one session runs at a time, so do not run checks in parallel. All of them take longer than
  two minutes: give the command a longer timeout or run it in the background.
- If a stub no longer fits after a change, `stubs.py` names it. Adapt it there.
- **After any change near `Sharing`, `Beamer`, `LateCopy`, or to anything that opens above the
  windows, run `check sharing`.** It looks at every frame the beamer shows. Reading the code did not
  find the leaks there; this did.
- The nested session cannot show: real monitors, unplugging while mirrored or on "Laptop",
  suspend, the lock screen, real apps.

**Keep tests here, not in the scratchpad**, so that the next session has them:

- `test/local/` is for your own scripts, trial QML, recordings and pictures. It is ignored by chezmoi
  and never gets into the repository. Look there first: something useful may exist already.
  A script `test/local/NAME.sh` that starts like those in `test/checks/`, but with
  `. "$(dirname "$0")/../lib.sh"; start`, runs with `test/bar check NAME`.
- What is useful for good belongs in `test/checks/` or `lib.sh`, which are in the public repository:
  only made-up data there. A new feature gets a check, a fixed bug a line in one.
- Delete recordings when done, they are large. `test/local/run` is deleted by itself.

## Installing

`test/bar install` refuses if the installed bar was changed since the copy was made. Afterwards the
log should end with "Configuration Loaded", with no errors before it. By hand: new files first,
wait a second, then the changed ones.

`~/.config/hypr/hyprland.lua` has the key bindings and starts the bar. Hyprland uses **Lua**
there: `hyprctl dispatch 'hl.dsp.…'` and `hyprctl eval`, not the old syntax, which can fail while
still exiting with 0. The API is in `/usr/share/hypr/stubs/hl.meta.lua`.
