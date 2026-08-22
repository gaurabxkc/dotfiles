pragma Singleton

import QtQuick
import Quickshell
import "root:/Config"
import "../lib/Icons.js" as Icons
import "../lib/Fmt.js" as Fmt

// What the OSD is currently showing.
//
// State lives here rather than in the window so that there is one source of
// truth across monitors, and so it can be driven and inspected over IPC. The
// windows are pure views onto it.
Singleton {
    id: root

    property bool shown: false
    property string icon: ""
    property real value: 0
    property color tint: Theme.primary

    // Every binding fires once as its service resolves. Showing the OSD then
    // would flash it on login, so the first value of each watcher is swallowed.
    property bool ready: false

    Timer {
        interval: 1500
        running: true
        onTriggered: root.ready = true
    }

    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: root.shown = false
    }

    function show(icon, value, tint) {
        root.icon = icon;
        root.value = value;
        root.tint = tint || Theme.primary;
        root.shown = true;
        hideTimer.restart();
    }

    // Driven by STATE, not by the keybind. The XF86 keys still call wpctl and
    // brightnessctl exactly as they always did; this watches the resulting
    // Pipewire and sysfs change, so it is equally correct when the volume moves
    // from pavucontrol or a headset button -- neither of which a bind-triggered
    // OSD would ever see.
    Connections {
        target: Audio
        enabled: root.ready

        function onVolumeChanged() {
            root.show(Fmt.ramp(Icons.volume, Audio.volume), Audio.volume, Theme.primary);
        }

        function onMutedChanged() {
            root.show(Audio.muted ? Icons.volumeMuted : Fmt.ramp(Icons.volume, Audio.volume), Audio.muted ? 0 : Audio.volume, Audio.muted ? Theme.outlineVariant : Theme.primary);
        }

        function onSourceMutedChanged() {
            root.show(Audio.sourceMuted ? Icons.micMuted : Icons.mic, 1, Audio.sourceMuted ? Theme.error : Theme.success);
        }
    }

    Connections {
        target: Brightness
        enabled: root.ready

        function onValueChanged() {
            root.show(Fmt.ramp(Icons.brightness, Brightness.value), Brightness.value, Theme.tertiary);
        }
    }
}
