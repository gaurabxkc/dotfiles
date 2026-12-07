import QtQuick
import Quickshell
import Quickshell.Hyprland
import "root:/Services"

// Keybinds that reach the shell directly, as Hyprland global shortcuts.
//
// The same actions are on IPC (BarIpc.qml), but a keybind that runs
// `qs -c shell ipc call ...` starts a whole qs process first -- about 80ms
// before the shell hears anything. A global shortcut is a Wayland event to
// the running shell, so the launcher opens on the next frame.
//
// Bound in hypr/modules/binds.lua as hl.dsp.global("quickshell:<name>").
Scope {
    component Key: GlobalShortcut {
        appid: "quickshell"
    }

    Key {
        name: "launcher"
        description: "App launcher"
        onPressed: Picker.show("drun")
    }
    Key {
        name: "runner"
        description: "Run a command"
        onPressed: Picker.show("run")
    }
    Key {
        name: "overview"
        description: "Overview: workspaces and windows"
        onPressed: Overview.toggle()
    }
    Key {
        name: "panel"
        description: "Control centre"
        onPressed: Panel.toggle()
    }
    Key {
        name: "themes"
        description: "Appearance: themes"
        onPressed: Gallery.show("theme")
    }
    Key {
        name: "wallpapers"
        description: "Appearance: wallpapers"
        onPressed: Gallery.show("wall")
    }
    Key {
        name: "prompts"
        description: "Appearance: prompts"
        onPressed: Gallery.show("prompt")
    }
    Key {
        name: "panels"
        description: "Appearance: panels"
        onPressed: Gallery.show("panel")
    }
}
