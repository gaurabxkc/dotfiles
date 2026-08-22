pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Panel backlight.
//
// Read straight from sysfs and written through brightnessctl, which is what the
// keybinds already call -- so a change from the bar and a change from the
// XF86MonBrightness keys go through the same path and cannot disagree.
//
// The floor is 5%, not 0: dragging an internal panel to zero blanks the screen
// with no on-screen way to recover it. That floor was in the waybar slider
// config and is kept here for the same reason.
Singleton {
    id: root

    readonly property string device: "intel_backlight"
    readonly property real minimum: 0.05

    property int raw: 0
    property int maximum: 1

    readonly property real value: maximum > 0 ? raw / maximum : 0

    FileView {
        id: currentFile
        path: "/sys/class/backlight/" + root.device + "/brightness"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const v = parseInt(text(), 10);
            if (!isNaN(v))
                root.raw = v;
        }
    }

    FileView {
        path: "/sys/class/backlight/" + root.device + "/max_brightness"
        onLoaded: {
            const v = parseInt(text(), 10);
            if (!isNaN(v) && v > 0)
                root.maximum = v;
        }
    }

    Process {
        id: setter
    }

    function setValue(v) {
        const clamped = Math.max(root.minimum, Math.min(1, v));
        setter.running = false;
        setter.command = ["brightnessctl", "-d", root.device, "set", Math.round(clamped * 100) + "%"];
        setter.running = true;
    }

    // sysfs does not always emit an inotify event for a backlight write, so the
    // watch above is backed by a slow poll. Without it the slider can sit stale
    // after a brightness key press.
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: currentFile.reload()
    }
}
