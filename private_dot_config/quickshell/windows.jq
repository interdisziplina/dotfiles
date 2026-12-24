# Visible windows as rectangles for slurp, cut off at the edges of their screen.
# Input: hyprctl -j monitors and clients, slurped into one array.
.[0] as $monitors | .[1][]
| . as $w | $monitors[] | select(.id == $w.monitor)
| select($w.mapped and ($w.hidden | not))
| select($w.workspace.id == .activeWorkspace.id or $w.workspace.id == .specialWorkspace.id)
| (if .transform % 2 == 1 then [.height, .width] else [.width, .height] end) as $size
| [$w.at[0], .x] as $l | [$w.at[1], .y] as $t
| ($l | max) as $x | ($t | max) as $y
| ([$w.at[0] + $w.size[0], .x + ($size[0] / .scale | floor)] | min) as $r
| ([$w.at[1] + $w.size[1], .y + ($size[1] / .scale | floor)] | min) as $b
| select($r - $x > 1 and $b - $y > 1)
| "\($x),\($y) \($r - $x)x\($b - $y)"
