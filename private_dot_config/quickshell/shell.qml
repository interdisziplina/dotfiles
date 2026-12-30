//@ pragma UseQApplication
//@ pragma Env __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json
// ^ Render on the Intel iGPU only. Without this, merely loading the NVIDIA EGL
//   driver can keep the dGPU awake. Programs opened from the bar are spawned by
//   Hyprland (Sys.launch), so they do not inherit it.
// One bar per screen; the others exist once and move to the screen in use.
// README.md explains how it all fits together.
import Quickshell

ShellRoot {
    readonly property int travelling: Travel.current      // keeps the travel log from the start
    readonly property bool several: Displays.several     // and the second screen as it was last time
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    NoteLine {}
    Launcher {}
    Centre {}
    Beamer {}
}
