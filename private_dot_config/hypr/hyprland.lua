-- hyprland.lua
-- Transcribed from hyprland.conf (hyprlang) to the Lua config format
-- introduced in Hyprland 0.55 (hyprlang deprecated as of that release).
-- Reference: https://wiki.hypr.land/Configuring/Start/

------------------------------
---- ENVIRONMENT VARIABLES ----
------------------------------
-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

-- Don't force apps onto the NVIDIA dGPU: that keeps it powered on all the time.
-- VA-API video decoding goes to the Intel iGPU (needs intel-media-driver);
-- use `prime-run <app>` for anything that should run on the dGPU.
-- (libva would otherwise probe renderD128 first, which is the NVIDIA card.)
hl.env("LIBVA_DRIVER_NAME", "iHD")
-- hl.env("LIBVA_DRIVER_NAME", "nvidia")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
-- hl.env("WLR_DRM_DEVICES", "/dev/dri/card2")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
-- hl.env("DRI_PRIME", "0")

-- -- Mesa/Intel Vulkan ICD only
-- hl.env("VK_ICD_FILENAMES", "/usr/share/vulkan/icd.d/intel_icd.x86_64.json")

-- -- Explicit Vulkan device selection (Intel is GPU id = 1)
-- hl.env("VK_INSTANCE_LAYERS", "VK_LAYER_MESA_device_select")
-- hl.env("VK_DEVICE_SELECT", "1")

-- -- Hardware video decoding via Intel
-- hl.env("LIBVA_DRIVER_NAME", "iHD")
-- hl.env("VDPAU_DRIVER", "va_gl")

-- -- Wayland graphics stack
-- hl.env("GBM_BACKEND", "native")
-- hl.env("EGL_PLATFORM", "wayland")

hl.env("XDG_SESSION_TYPE", "wayland")

hl.config({
	cursor = {
		no_hardware_cursors = true,
		use_cpu_buffer = true,
	},
})

-- eDP-1 advertises HDR, but its driver output can't do it: auto-switching for
-- fullscreen HDR apps (e.g. Obsidian) gives washed-out grey colours.
hl.config({
	render = {
		cm_auto_hdr = 0,
	},
})

------------------
---- MONITORS ----
------------------
-- https://wiki.hypr.land/Configuring/Basics/Monitors/

-- hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 2, mirror = "eDP-1" })
-- -- hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto", scale = 1, mirror = "eDP-1" })
hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto", scale = 1 })

---------------------
---- MY PROGRAMS ----
---------------------

local terminal = "kitty"
local fileManager = "dolphin"
local menu = "wofi --show drun"
local wsScript = "~/.config/hypr/workspace_if_not_fullscreen.sh"
local monitorSwapScript = "~/.config/hypr/move_workspace_to_other_monitor.sh"

-------------------
---- AUTOSTART ----
-------------------

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- exec-once has no direct keyword in Lua; subscribe to the session-start event
-- instead, which fires once per Hyprland session.
hl.on("hyprland.start", function()
	-- Metro bar (~/.config/quickshell); falls back to waybar if quickshell is missing
	hl.exec_cmd("sh -c 'if command -v qs >/dev/null; then exec qs; else mako & exec waybar; fi'")
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("hypridle")
	-- hl.exec_cmd("mako") -- notifications now come from the bar; mako only comes with waybar, above (its service is masked)
	hl.exec_cmd("update-wallpapers")
	hl.exec_cmd("insert-symbol-daemon")
	hl.exec_cmd(terminal)
end)


-- Plain `exec` (re-runs on every config reload, not just session start) has
-- no special keyword either -- a top-level hl.exec_cmd() call runs whenever
-- this file is (re)loaded, which is the equivalent behavior.
hl.exec_cmd('gsettings set org.gnome.desktop.interface gtk-theme "Adwaita-Dark"')
hl.exec_cmd('gsettings set org.gnome.desktop.interface color-theme "prefer-dark"')
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- hl.on("hyprland.start", function()
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)

-----------------------------
---- ENVIRONMENT VARIABLES ----
-----------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

---------------------
---- LOOK AND FEEL ----
---------------------
-- https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
	general = {
		gaps_in = 5,
		gaps_out = 20,

		border_size = 2,

		col = {
			active_border = {
				colors = {
					"rgba(5bcefaee)",
					"rgba(f5a9b8ee)",
					"rgba(ffffffee)",
					"rgba(f5a9b8ee)",
					"rgba(5bcefaee)",
				},
				angle = 45,
			},
			inactive_border = "rgba(595959aa)",
		},

		resize_on_border = false,

		allow_tearing = false,

		layout = "dwindle",
	},

	decoration = {
		rounding = 10,

		active_opacity = 1.0,
		inactive_opacity = 1.0,

		shadow = {
			enabled = true,
			range = 4,
			render_power = 3,
			color = "rgba(1a1a1aee)",
		},

		blur = {
			enabled = true,
			size = 3,
			passes = 1,
			vibrancy = 0.1696,
		},
	},

	dwindle = {
		-- pseudotile = true, -- master switch for pseudotiling; toggled via keybind below
		preserve_split = true,
	},

	master = {
		new_status = "master",
	},

	misc = {
		force_default_wallpaper = -1,
		disable_hyprland_logo = false,
	},
})

-- Tabbed groups (SUPER+T). Hyprland's default for all of this is plain yellow.
-- Same border as ordinary windows.
local groupBorder = {
	colors = { "rgba(5bcefaee)", "rgba(f5a9b8ee)", "rgba(ffffffee)", "rgba(f5a9b8ee)", "rgba(5bcefaee)" },
	angle = 45,
}
hl.config({
	group = {
		col = {
			border_active = groupBorder,
			border_inactive = "rgba(595959aa)",
			border_locked_active = groupBorder,
			border_locked_inactive = "rgba(595959aa)",
		},
		groupbar = { -- plain titles with a thin line, as by default, minus the yellow
			col = {
				active = "rgba(f5a9b8ee)",
				inactive = "rgba(595959aa)",
				locked_active = "rgba(5bcefaee)",
				locked_inactive = "rgba(595959aa)",
			},
		},
	},
})

-- Animations: named curves via hl.curve(), then hl.animation({...}) per leaf.
-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })

hl.config({
	animations = {
		enabled = true,
	},
})

hl.animation({ leaf = "windows", enabled = true, speed = 7, bezier = "myBezier" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 7, bezier = "default", style = "popin 80%" })
hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 8, bezier = "default" })
hl.animation({ leaf = "fade", enabled = true, speed = 7, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "default" })

---------------
---- INPUT ----
---------------
-- https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
	input = {
		kb_layout = "de",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",

		follow_mouse = 1,

		sensitivity = 0,

		touchpad = {
			natural_scroll = true,
		},
	},

	gestures = {
		-- workspace_swipe = false,
	},
})

-- Example per-device config
-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/
hl.device({
	name = "epic-mouse-v1",
	sensitivity = -0.5,
})

--------------------
---- KEYBINDINGS ----
--------------------
-- https://wiki.hypr.land/Configuring/Basics/Binds/

local mainMod = "SUPER"

hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.close())
-- Logging out is in the control centre, where it takes a second click
-- hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
-- hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("nwg-drawer"))
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd("firefox"))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
-- hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit")) -- dwindle only
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("~/.config/hypr/launcher.sh"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd("i3-rate-photo"))
hl.bind("Print", hl.dsp.exec_cmd("GRIM_DEFAULT_DIR=~/Pictures/Screenshots grim"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("sh -c 'GRIM_DEFAULT_DIR=~/Pictures/Screenshots grim -g \"$(slurp)\"'"))

hl.bind(mainMod .. " + t", hl.dsp.group.toggle())
hl.bind(mainMod .. " + o", hl.dsp.group.next())
hl.bind(mainMod .. " + SHIFT + o", hl.dsp.group.prev())

-- Move focus with mainMod + vim keys
hl.bind(mainMod .. " + h", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + j", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + k", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + l", hl.dsp.focus({ direction = "d" }))

hl.bind(mainMod .. " + period", hl.dsp.exec_cmd("insert-symbol"))

-- Switch workspaces with mainMod + [0-9]; move active window to a
-- workspace with mainMod + SHIFT + [0-9]
for i = 1, 9 do
	hl.bind(mainMod .. " + " .. i, hl.dsp.exec_cmd(wsScript .. " " .. i))
	hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + 0", hl.dsp.exec_cmd(wsScript .. " 10"))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }))

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Share the workspace in view with a beamer; once more ends it (~/.config/quickshell/Sharing.qml)
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("qs ipc call sharing toggle"))
-- Moves the workspace to the other monitor instead; not bound at the moment
-- hl.bind(mainMod .. " + CTRL + M", hl.dsp.exec_cmd(monitorSwapScript))

hl.bind("switch:Lid Switch", hl.dsp.exec_cmd("sh -c 'hyprlock & sleep 0.1 && systemctl suspend'"), { locked = true })

-----------------------------
---- WINDOWS AND WORKSPACES ----
-----------------------------
-- https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example windowrule v1
-- hl.window_rule({ match = { class = "^(kitty)$" }, float = true })

-- Example windowrule v2
-- hl.window_rule({ match = { class = "^(kitty)$", title = "^(kitty)$" }, float = true })

-- hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" }) -- you'll probably like this

-- hl.window_rule({ match = { class = "kitty" }, move = "cursor -50% -50%" }) -- moves kitty to the center of the cursor
--
--

