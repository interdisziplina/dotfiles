//@ pragma UseQApplication
//@ pragma Env __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json
// ^ Render on the Intel iGPU only. Without this, merely loading the NVIDIA EGL
//   driver can keep the dGPU awake. Programs opened from the bar are spawned by
//   Hyprland (Sys.launch), so they do not inherit it.
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    NoteLine {}
    Launcher {}
    Centre {}
}
