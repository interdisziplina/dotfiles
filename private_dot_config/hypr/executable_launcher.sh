#!/usr/bin/bash
# The bar's launcher (~/.config/quickshell/Launcher.qml); tofi if the bar is not running,
# or cannot answer because its files are broken (qs then says so, but reports success).
answer=$(qs ipc call launcher toggle 2>&1) && [ -z "$answer" ] && exit
tofi-drun | xargs -I{} hyprctl dispatch 'hl.dsp.exec_cmd("{}")'
