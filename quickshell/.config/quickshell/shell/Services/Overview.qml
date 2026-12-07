pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Whether the overview (Touch/OverviewWindow.qml) is open, and which
// workspace it is showing. Opened by the bottom-edge swipe in tablet mode,
// the quickshell:overview global shortcut, or `qs -c shell ipc call overview
// toggle`.
Singleton {
    id: root

    property bool open: false
    property int workspace: 1

    function show() {
        Hyprland.refreshToplevels();
        Hyprland.refreshWorkspaces();
        root.workspace = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1;
        root.open = true;
        // focusedWorkspace can go stale when a workspace is destroyed under
        // it; ask Hyprland and correct a frame later if it disagrees.
        active.running = true;
    }

    Process {
        id: active
        command: ["hyprctl", "activeworkspace", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const id = JSON.parse(text).id;
                    if (id > 0)
                        root.workspace = id;
                } catch (e) {}
            }
        }
    }
    function hide() {
        root.open = false;
    }
    function toggle() {
        if (root.open)
            hide();
        else
            show();
    }

    // HyprlandToplevel.address may or may not carry the 0x; the selector needs it.
    function sel(address) {
        const a = String(address);
        return "'address:" + (a.startsWith("0x") ? a : "0x" + a) + "'";
    }
    function dispatch(d) {
        Quickshell.execDetached(["hyprctl", "dispatch", d]);
    }
    function focusWindow(address) {
        dispatch("hl.dsp.focus({window=" + sel(address) + "})");
        hide();
    }
    function closeWindow(address) {
        dispatch("hl.dsp.window.close({window=" + sel(address) + "})");
        refresh.restart();
    }
    function moveWindow(address, ws) {
        dispatch("hl.dsp.window.move({workspace=" + ws + ", follow=false, window=" + sel(address) + "})");
        refresh.restart();
    }
    function goTo(ws) {
        dispatch("hl.dsp.focus({workspace=" + ws + "})");
        hide();
    }

    // Window positions come from lastIpcObject, which only updates on refresh.
    Timer {
        id: refresh
        interval: 250
        onTriggered: {
            Hyprland.refreshToplevels();
            Hyprland.refreshWorkspaces();
        }
    }

    IpcHandler {
        target: "overview"
        function toggle(): void {
            root.toggle();
        }
    }
}
