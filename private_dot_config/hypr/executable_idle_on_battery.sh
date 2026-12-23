#!/usr/bin/bash
# Battery-only idle actions for hypridle. On power (AC or USB-C) nothing happens.
# Usage: idle_on_battery.sh {dim|undim|screen-off|screen-on|suspend}
#
# A marker file records whether we actually dimmed, so "undim" never restores
# a stale brightness when the dim step was skipped (e.g. because on power).

on_battery() { [[ "$(cat /sys/class/power_supply/BAT0/status)" == "Discharging" ]]; }
marker="${XDG_RUNTIME_DIR:-/tmp}/hypridle-dimmed"
dpms() { hyprctl dispatch "hl.dsp.dpms({ action = \"$1\" })" >/dev/null; }

case "$1" in
	dim)
		on_battery || exit 0
		brightnessctl -s set 10%
		brightnessctl -sd tpacpi::kbd_backlight set 0
		touch "$marker"
		;;
	undim)
		[[ -e "$marker" ]] || exit 0
		brightnessctl -r
		brightnessctl -rd tpacpi::kbd_backlight
		rm -f "$marker"
		;;
	screen-off) on_battery && dpms off ;;
	screen-on)  dpms on ;;
	suspend)    on_battery && systemctl suspend ;;
	*) echo "usage: $0 {dim|undim|screen-off|screen-on|suspend}" >&2; exit 2 ;;
esac
exit 0
