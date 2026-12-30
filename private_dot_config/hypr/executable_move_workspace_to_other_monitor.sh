#!/bin/bash
set -euo pipefail

# Under Hyprland's Lua config root, `hyprctl dispatch <keyword> <args>` (the
# old hyprlang form) is rejected -- silently, since hyprctl still exits 0.
# The working form wraps a real hl.dsp.* call, e.g.:
#   hyprctl dispatch 'hl.dsp.focus({ workspace = 3 })'
# Verified against the live compositor: the replacement for
# moveworkspacetomonitor is hl.dsp.workspace.move({ workspace, monitor }),
# not hl.dsp.workspace.move_to_monitor (which doesn't exist).

# While the bar shares a workspace with a beamer, that monitor lies far off (Sharing.qml).
# Nothing else may get onto it then.
if hyprctl monitors -j | jq -e 'any(.[]; .x >= 20000)' >/dev/null; then
  exit 0
fi

# Get currently focused workspace (works even if empty)
focused_workspace_json=$(hyprctl activeworkspace -j)
focused_workspace_id=$(echo "$focused_workspace_json" | jq '.id')
focused_workspace_monitor=$(echo "$focused_workspace_json" | jq -r '.monitor')
focused_workspace_windows=$(echo "$focused_workspace_json" | jq '.windows')

# Get the other monitor
monitors=($(hyprctl monitors -j | jq -r '.[].name'))
for mon in "${monitors[@]}"; do
  if [[ "$mon" != "$focused_workspace_monitor" ]]; then
    other_monitor=$mon
    break
  fi
done

if [[ "$focused_workspace_windows" -gt 0 ]]; then
  # Case 1: Workspace has windows — move to other monitor
  hyprctl dispatch "hl.dsp.workspace.move({ workspace = ${focused_workspace_id}, monitor = \"${other_monitor}\" })"
  hyprctl dispatch "hl.dsp.focus({ monitor = \"${other_monitor}\" })"
else
  # Case 2: Empty workspace — pull focused workspace from other monitor
  other_ws=$(hyprctl workspaces -j | jq ".[] | select(.monitor == \"$other_monitor\" and .focused == true)")
  if [[ -n "$other_ws" ]]; then
    other_ws_id=$(echo "$other_ws" | jq '.id')
    hyprctl dispatch "hl.dsp.workspace.move({ workspace = ${other_ws_id}, monitor = \"${focused_workspace_monitor}\" })"
    hyprctl dispatch "hl.dsp.focus({ monitor = \"${focused_workspace_monitor}\" })"
  fi
fi
