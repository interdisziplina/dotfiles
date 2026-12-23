#!/usr/bin/bash
set -euo pipefail
WORKSPACE="$1"

# Under Hyprland's Lua config root, `hyprctl dispatch workspace N` (the old
# hyprlang keyword form) is rejected -- and rejected silently, since hyprctl
# still exits 0 in that case. The working form wraps a real hl.dsp.* call:
#   hyprctl dispatch 'hl.dsp.focus({ workspace = N })'
dispatch_workspace() {
	hyprctl dispatch "hl.dsp.focus({ workspace = ${WORKSPACE} })"
}

fullscreen_state=$(hyprctl -j activewindow | jq '.fullscreen')

if [[ "$fullscreen_state" == "null" ]]
then
  dispatch_workspace
  exit 0
fi

if [[ "$fullscreen_state" -eq 2 ]]
then
  exit 0
fi

dispatch_workspace
