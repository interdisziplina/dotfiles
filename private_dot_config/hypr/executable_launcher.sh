#!/usr/bin/bash
# The bar's launcher (~/.config/quickshell/Launcher.qml); tofi if the bar is not running.
qs ipc call launcher toggle >/dev/null 2>&1 && exit
tofi-drun | xargs -I{} hyprctl dispatch 'hl.dsp.exec_cmd("{}")'
