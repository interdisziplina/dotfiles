# Metro bar

A [Quickshell](https://quickshell.org) desktop for Hyprland, drawn as a metro map. One
striped line runs across the screen: through the workspaces, up into a tunnel, down past
the window title and into the gauges. Everything else branches off that line.

| What | Where | Opened by |
|---|---|---|
| Workspaces, title, gauges, tray, date | the bar, on every screen | always there |
| Moving a window to another workspace | its icon in the bar | drag it onto another station; let go elsewhere to leave it |
| Sharing one workspace with a beamer | the projector sign at its station; a snowflake while the picture is frozen | right click a station's number, "Share" in the control centre, or `Super+Shift+M` for the one in view |
| Launcher: apps, recent files, sums, clipboard | branches off the bar | `Super+D` |
| Calendar, today's holiday, birthdays, travel log, missed notifications | under the date | click the date; point at a day for its birthdays and travels (it makes room meanwhile), click it to keep them, click a name for Wikipedia |
| Control centre: switches, sliders, timer, themes, power | under the terminus | click the round sign at the right end |
| Putting the bar away, on this screen | the corner below its left end | click it; click the top left corner of the screen to bring it back |
| Notifications | branch line down the right edge | arrive by themselves |
| Holidays: fairy lights at Christmas, sparklers on New Year's Eve that open into fireworks at midnight, eggs at Easter, and a little picture on some sixty other days: German feasts from Three Kings to Advent, and days of mathematics, computers and science, such as Pi Day and Petrov Day | under the line between the islands, or instead of the dots of empty stations | the date |

## Ideas behind it

- **It is a metro map.** Workspaces are stations, the active one has the train; a list is a
  line with stops; a switch is a platform a train pulls into. New things should fit in.
- **One clean sweep.** Things animate towards their *final* place, never after a target that is
  itself moving (see `finalWidth` in `Station.qml`).
- **Hover for detail.** The hovered item grows, its neighbours shrink to icons, and the total
  width stays the same, so nothing else moves (`GaugeRow.qml`, `SwitchRow.qml`).
- **Quiet.** No prominent clock, and no hours in view unless pointed at.
- **Asleep when idle.** Events rather than polling; no endless animations. The exceptions are
  listed under [What runs when](#what-runs-when).

## Files

`shell.qml` starts everything: one `Bar` per screen, and one each of `NoteLine`, `Launcher`
and `Centre`, which move to the screen where they are needed.

**State and logic** (singletons, usable by name from every file; they draw nothing)

| File | Holds |
|---|---|
| `Sys.qml`, `hungry.py` | CPU, memory, disk, network, sound, brightness, battery, media player; starting programs; finding icons; `hungry.py` finds the app using the most memory, on hover only |
| `Modes.qml` | control centre open or not, bars put away, stay awake, night light, timer |
| `Displays.qml` | a second monitor: extend, mirror, or only one of the two; remembered for each monitor |
| `Sharing.qml` | the workspace shared with a beamer: moves it between the two screens |
| `Notes.qml` | the notification server, what is on screen, what was missed, "Quiet" |
| `Apps.qml` | installed apps, how often each is started, search and ranking, all launcher results together |
| `Places.qml`, `places.py` | recent files and folders, which apps open them, file actions |
| `Calc.qml` | sums and conversions, reckoned by `qalc` |
| `Clips.qml`, `clips.sh`, `scrub.py` | clipboard history, kept by `cliphist` in memory; `scrub.py` wipes deleted entries |
| `Recorder.qml`, `windows.jq` | screen recording with `wf-recorder` |
| `Travel.qml` | the travel log: time per workspace and day |
| `Theme.qml` | palettes, colour functions, measurements, fonts; also writes the lock screen's colours |
| `Feasts.qml` | which holiday it is, and the colours of its decorations |
| `Birthdays.qml` | whose birthday it is: some 460 people from mathematics, computing, science, philosophy and a little beyond, in `birthdays.json`, and their signs in `signs.json` |
| `Lines.qml` | the small talk, picked at random |

**What you see**

| File | Draws |
|---|---|
| `Bar.qml` | the bar: islands, line, train, title, tray, date |
| `Tunnel.qml` → `Wire.qml`, `Motif.qml` | the holiday decorations between the islands: lights, fireworks, or the pictures in `motifs.json` |
| `Egg.qml` | an egg for an empty station |
| `Corner.qml` | the corner that puts the bar away |
| `Station.qml` → `AppIcon.qml` | one workspace and its windows' icons |
| `Carry.qml` | an icon being dragged to another workspace |
| `GaugeRow.qml` → `Gauge.qml`, `Player.qml` | the gauges, and the music stop, which is a gauge with controls |
| `Terminus.qml` | the round sign at the end of the line |
| `Calendar.qml` → `TravelMap.qml`, `NoteList.qml` | the popup under the date |
| `Centre.qml` → `SwitchRow.qml`, `Switch.qml`, `Rail.qml` | the control centre |
| `Launcher.qml` → `Stops.qml` | the launcher and its two lists |
| `NoteLine.qml` → `NoteCard.qml`, `Entry.qml` | notifications on screen; `Entry` is the data of one |
| `Beamer.qml` → `LateCopy.qml` | what covers the beamer while its workspace is open on the laptop |
| `Ribbon.qml`, `Track.qml` | one stripe of a line; a plain piece of track |

## Commands

```
qs ipc call launcher toggle
qs ipc call centre   toggle | awake | night | timer 25      (timer 0 cancels)
qs ipc call notes    dismiss | clear | dnd
qs ipc call recorder stop
qs ipc call displays set extend | mirror | laptop | external
qs ipc call sharing  toggle                                 the workspace in view; once more ends it
qs ipc call feasts   set christmas | silvester | newyear | easter | off    a look at one on any day, until the bar reloads; other names: see `motifs.json`
qs ipc call theme    set moss | next | list
qs log                                                      errors and warnings
```

## What is stored where

Nothing personal lies in this folder.

| File | Contents |
|---|---|
| `settings.json` (here) | the chosen palette |
| `~/.local/state/metro-modes.json` | night light times and warmth |
| `~/.local/state/metro-launcher.json` | how often each app was started |
| `~/.local/state/metro-places.json` | up to 100 paths opened from the launcher, and the apps picked for each file type |
| `~/.local/state/metro-travel.json` | per day: seconds per workspace, number of trips. No titles or apps |
| `~/.local/state/metro-displays.json` | the arrangement chosen for each monitor, by the name and serial number it gives |
| `~/.local/state/metro-lock.conf` | colours for hyprlock, written whenever the theme changes |
| `~/.local/state/metro-calc/` | qalc's settings, apart from your own |
| `$XDG_RUNTIME_DIR/metro-clips-*/` | the clipboard history: in memory, gone after a restart |
| `~/Videos/Recordings/` | screen recordings |

Notifications are never written to disk. Timer, stay awake, night light, Quiet, a shared workspace and a bar put away survive a
reload of the bar, not a restart (`PersistentProperties`). A travel log that cannot be read is
put aside as `metro-travel.json.damaged`, and a recording is finished properly when the bar
reloads.

## What runs when

| | How often |
|---|---|
| CPU, memory, network counters | every 4 s, on battery every 10 s |
| Network counters during a big transfer | every 2 s |
| Details of a hovered gauge | every second, only while hovered |
| Disk | every 5 minutes |
| Clock, travel log (with one `hyprctl locked`) | every minute; the travel log not while you are away |
| Music position | as often as the train moves a pixel, at most once a second, only while playing |
| Notification countdown | 15 times a second, only while a card counts down |
| Clipboard | `wl-paste` waits for the next copy |
| Copy for the beamer | every frame, only while the shared workspace is open on the laptop |
| Brightness | `udevadm` waits for the next change |

CPU, memory, network and disk rest after six minutes without input, when the screen is locked,
unless "Awake" is on or a workspace is shared, and while the bar is put away on every screen. Recent files, clipboard entries and sums are looked up only while the launcher is open.

## Programs it uses

Needed: `quickshell`, `hyprland`, Inter Display, IosevkaTerm Nerd Font.
For single features: `brightnessctl`, `hyprsunset`, `wf-recorder` + `slurp` + `jq`,
`cliphist` + `wl-clipboard`, `qalc`, `zoxide`, `python-gobject`, `kitty`, `btop`, `nmtui`,
`pavucontrol`, `blueman`, `nemo`.

Specific to this laptop: the Intel GPU's address in `Recorder.qml`, the `intel_backlight`
path in `Sys.qml`, and the first lines of `shell.qml`, which keep the NVIDIA card asleep.

## Changing something

`test/bar` tries changes in a hidden session before they are installed: `test/bar edit` makes a
copy, `check` runs the checks on it, `install` puts it into place. `CLAUDE.md` describes it.

The bar reloads by itself when a file is saved with a change. If the new version has an error,
the old one keeps running, recordings included, and `qs log` says why; only `qs ipc` gets no
answer until the file is repaired. Some things to know:

- **New files first.** Copy a new file here before saving the file that uses it, else the
  reload may miss it. Saving any further change reloads once more (`touch` alone does not).
- **No new inline components** (`component X: …`) in a running bar: hot reload cannot take
  them. Give them a file of their own.
- **Start programs with `Sys.launch`.** Hyprland then spawns them; started from the bar they
  would inherit its environment, which hides the NVIDIA card. `execDetached` is for small helpers.
- **Quote everything** that goes into a shell command with `Apps.quote`: file names, answers,
  anything not written here.
- **Foreign text is plain text**, song titles included. Otherwise it could load pictures from the
  internet. Set `textFormat: Text.PlainText`. Only notification bodies may
  carry simple markup, after `Entry.clean`.
- **Focus a window with `Sys.focusWindow`.** Hyprland answers `activate()` only by marking it urgent.
- **Icon and app lookups** must mention `DesktopEntries.applications.values.length`, or they are
  not repeated once the app list has loaded.
- **Nothing private on the beamer.** Whatever new thing opens over the windows has to be named in
  `Sharing.aside`, which stops the copy meanwhile. Layers of other programs do so by themselves.
- **Colours** come from `Theme.tint(t, fallback)`, where `t` is the place along the bar from 0 to
  1. Then they work in all palettes, the ones that change along the line too.
- **Try it in a copy** in a nested Hyprland session, with `Sys.launch` stubbed. A second bar in the
  same session would fight over notifications and layers.

### Recipes

- **A palette:** an entry in `Theme.palettes`; it appears in the control centre by itself.
- **A gauge:** a `G { … }` in `GaugeRow.qml`, and its id in `gauges`. For details on hover set
  `expandable`, `detail1` and `detail2`; figures only needed then are gathered in `Sys.qml`
  while `Sys.detail` names the gauge.
- **A switch:** a `Switch { … }` in a `SwitchRow` in `Centre.qml`; set `count` if a row holds
  other than three.
- **A launcher result:** an object with `action: true`, `id`, `name`, `genericName`, `glyph` and
  `run()`, returned from `Apps.destinations`; `stay: true` keeps the launcher open after Enter.
- **A message from the bar:** `Notes.post({ app, glyph, summary, body, total, run })`.
- **A holiday:** its day in `Feasts.fixed`, `Feasts.nerdy` (give way to feasts) or `Feasts.on`, and a picture by the same name in `motifs.json`;
  `Feasts.qml` describes the format. Few bold shapes, as they are 15 pixels large. Slight, and still.
- **A birthday:** a line in `birthdays.json`; `Birthdays.qml` describes the format. Its drawing goes into `signs.json`, a small figure or a formula as paths; without one, the few characters of `sign` are shown.
- **More small talk:** a line in `Lines.qml`.
