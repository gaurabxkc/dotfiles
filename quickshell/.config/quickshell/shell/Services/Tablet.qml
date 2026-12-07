pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "root:/Services"

// Tablet mode, as hypr/modules/touch.lua sees it.
//
// touch.lua owns the state and writes it to $XDG_RUNTIME_DIR/desk-touch.state,
// three lines (see read_state() there):
//
//   0-3           the transform applied to eDP-1
//   laptop|tablet what the fold-back switch last said
//   auto|on|off   the override
//
// This only reads it. Every change goes back through touch.lua (hyprctl eval),
// so the rotation, the keyboard gesture and the shell can never disagree.
Singleton {
    id: root

    property int transform: 0
    property bool folded: false
    property string override: "auto"
    // Rotation lock: the accelerometer is ignored (DeskTouch.set_lock).
    property bool locked: false

    // Mirrors DeskTouch.enabled(): the switch the whole touch layout follows.
    readonly property bool active: override === "on" || (override !== "off" && folded)
    readonly property bool portrait: transform % 2 === 1

    // How much bigger the shell's interactive surfaces draw while active.
    // 1.3 takes the bar from 32 to ~42 px and menu rows from 30 to 39: at
    // scale 1.2 on this 14" panel that is 7-9 mm, a fingertip.
    readonly property real zoom: active ? 1.3 : 1

    // The bar chip a finger last tapped open (Widgets/Pill.qml). One at a
    // time, so tapping the next chip closes the previous drawer.
    property Item revealed: null

    // auto -> off -> on -> auto. "off" first because the usual reason to touch
    // this is "folded, but I don't want tablet mode right now".
    function cycle() {
        set(override === "auto" ? "off" : override === "off" ? "on" : "auto");
    }

    function setLock(on) {
        Quickshell.execDetached(["hyprctl", "eval", "DeskTouch.set_lock(" + (on ? "true" : "false") + ")"]);
    }

    function set(mode) {
        Quickshell.execDetached(["hyprctl", "eval", "DeskTouch.set_override('" + mode + "')"]);
    }

    FileView {
        id: file

        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/desk-touch.state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const l = text().split("\n");
            root.transform = parseInt(l[0], 10) || 0;
            root.folded = l[1] === "tablet";
            root.override = l[2] === "on" || l[2] === "off" ? l[2] : "auto";
            root.locked = l[3] === "locked";
        }
        onLoadFailed: {
            root.transform = 0;
            root.folded = false;
            root.override = "auto";
            root.locked = false;
        }
    }

    // Belt and braces: inotify cannot watch a file that does not exist yet,
    // and touch.lua fires signal 10 on every posture change and override.
    Connections {
        target: BarSignals
        function onFired(n) {
            if (n === 10)
                file.reload();
        }
    }
}
