import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// privacy: appears only while the screen is being shared or something is
// recording from a microphone.
//
// Screen sharing is Hyprland's own `screencast` event. Microphone use is any
// application stream that takes audio IN, less the ones that only watch a
// monitor port -- volume meters and EasyEffects are not listening to you.
Pill {
    id: root

    property bool sharing: false

    // "Stream/Input/Audio" is PipeWire's own name for an application that is
    // recording. Asked for by class rather than through isSink/isStream,
    // whose sense for a capture stream is easy to get backwards.
    readonly property var listeners: Pipewire.nodes.values.filter(n => {
        const p = n.properties || {};
        if (p["media.class"] !== "Stream/Input/Audio")
            return false;
        if (p["stream.monitor"] === "true" || p["stream.capture.sink"] === "true")
            return false;
        return !/easyeffects|pavucontrol|quickshell|waybar|cava/i.test((p["application.name"] || "") + " " + (n.name || ""));
    })

    PwObjectTracker {
        objects: root.listeners
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "screencast")
                root.sharing = event.data.split(",")[0] === "1";
        }
    }

    shown: sharing || listeners.length > 0

    Tip {
        item: root
        active: root.hovered
        x: root.pointerX
        y: root.pointerY
        text: {
            const lines = [];
            if (root.sharing)
                lines.push("Screen is being shared");
            for (const n of root.listeners)
                lines.push((n.properties["application.name"] || n.description || n.name) + " is using the microphone");
            return lines.join("\n");
        }
    }

    // icon-size 12, icon-spacing 8; the icons waybar took from the icon theme.
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Glyph {
            visible: root.sharing
            text: "\u{F0CA4}"
        }

        Glyph {
            visible: root.listeners.length > 0
            text: "\u{F036C}"
        }
    }
}
