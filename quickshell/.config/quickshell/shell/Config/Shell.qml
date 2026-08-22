pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Is this shell the one the session actually boots?
//
// Reads the same one-word ~/.config/hypr/shell.conf that autostart.lua and
// binds.lua read. It answers one question that several components need:
//
//   primary  -- waybar and swaync are NOT running. Take the top edge, reserve
//               an exclusive zone, own the notification bus.
//   not      -- they are. Sit at the bottom edge with no exclusive zone and
//               leave the bus alone, so both stacks can run side by side while
//               the port is checked against the real thing.
//
// Absent or misspelt means NOT primary, matching autostart: the failure mode is
// the passive one that cannot fight the running desktop.
Singleton {
    id: root

    property bool primary: false

    FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/shell.conf"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: {
            const word = text().trim().split(/\s+/)[0];
            root.primary = word === "quickshell";
        }
        onLoadFailed: root.primary = false
    }
}
