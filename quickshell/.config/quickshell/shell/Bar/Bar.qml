import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The bar: one per monitor.
//
// Normally it takes the profile's edge with a real exclusive zone. In preview
// mode (Config/Shell.qml) it sits on the BOTTOM edge instead, reserves nothing
// and paints a flat black backdrop, so it can run under a live waybar and be
// captured against it.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    // The namespace the layer rules in hypr/modules/decorations.lua target.
    WlrLayershell.namespace: Shell.preview ? "quickshell:bar-preview" : "quickshell:bar"

    anchors {
        left: true
        right: true
        top: Shell.primary && Sizing.atTop
        bottom: !(Shell.primary && Sizing.atTop)
    }

    // Replaces modules/waybar-special-fullscreen.lua entirely -- 85 lines that
    // probed the waybar layer namespace and fired `pkill -SIGUSR1 waybar`,
    // because waybar had no way to hide itself when a SPECIAL workspace held a
    // fullscreen window. Here the same state is a property binding.
    readonly property bool specialFullscreen: {
        const mon = Hyprland.monitorFor(root.screen);
        if (!mon)
            return false;

        // Only the special workspace the monitor is CURRENTLY SHOWING counts.
        //
        // The lua this replaced tested `m.active_special_workspace`, and the
        // distinction is not academic: a fullscreen window parked in a special
        // workspace that is closed -- a music player on SUPER+M, say -- is not
        // covering anything, and hiding the bar for it hides the bar for as long
        // as that player is open, which is all day. Scanning every workspace for
        // ws.id < 0 && hasFullscreen was doing exactly that.
        //
        // There is no property for the shown special workspace, so it comes from
        // the monitor's last IPC object, which is why the Connections below
        // refreshes monitors when Hyprland says one opened or closed.
        const ipc = mon.lastIpcObject;
        const shown = ipc && ipc.specialWorkspace ? ipc.specialWorkspace.id : 0;
        if (!shown)
            return false;

        for (const ws of Hyprland.workspaces.values) {
            if (ws.id === shown && ws.hasFullscreen)
                return true;
        }
        return false;
    }

    // Neither side of that test updates on its own, and both were caught out.
    //
    // lastIpcObject is documented as stale until refreshMonitors(), so the
    // "which special workspace is shown" half needs a refresh. hasFullscreen
    // needs one too, which is less obvious: it latches. A window that was once
    // fullscreen in a special workspace kept reporting hasFullscreen forever --
    // hyprctl said `fullscreen: 0, hasfullscreen: false` for the same workspace
    // while Quickshell still said true -- so the bar hid itself permanently and
    // the only symptom was no layer surface at all.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "fullscreen") {
                Hyprland.refreshMonitors();
                Hyprland.refreshWorkspaces();
            }
        }
    }

    visible: !specialFullscreen

    // A slab profile needs a window taller than the bar it draws, because the
    // slabs grow downward into it and a popup cannot animate as the same
    // surface getting taller. So the window becomes a transparent canvas and
    // two things keep it from taking over the screen:
    //
    //   exclusiveZone   only the resting row reserves space, so windows tile
    //                   against the bar rather than against the canvas
    //   mask            input is clipped to the slabs themselves, so the empty
    //                   space around and below them stays click-through
    //
    // Without the mask this is a full-width invisible pane across the top of
    // every screen, and the desktop under it stops responding.
    // Tablet mode draws the strip bigger (Widgets/Zoom.qml). Not the slab
    // canvas: its reveals and mask are measured in window pixels.
    readonly property real zoom: Sizing.slabbed ? 1 : Tablet.zoom

    implicitHeight: Math.round(Sizing.windowHeight * zoom)
    color: Shell.preview ? "#000000" : Sizing.transparentBar ? "transparent" : Theme.surface

    // The zone is always stated outright rather than left to ExclusionMode.Auto,
    // which derives it from the window's size: right for a bar-height window,
    // badly wrong for the slabs canvas, where it would reserve all 412px.
    //
    // Both are plain bindings for a reason. Assigning exclusiveZone forces
    // exclusionMode to Normal, so declaring the mode as Ignore alongside a zone
    // does not work -- the assignment wins and the non-primary bar quietly
    // reserved 52px next to a live waybar, which is exactly what running at the
    // bottom edge is supposed to avoid. Naming Normal here means the two agree
    // and a zone of 0 does the same job Ignore did.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: !Shell.primary ? 0 : Sizing.slabbed ? Sizing.height + Sizing.edgeMargin : Math.round((Sizing.height + Sizing.marginBottom) * zoom)

    mask: Sizing.slabbed && slabs.item ? slabs.item.region : null

    // Tablet mode: pull the bar down to open the control centre. A tap on a
    // chip still lands, since the chip's TapHandler gives way only once the
    // finger has moved past the drag threshold.
    DragHandler {
        id: pull
        target: null
        enabled: Tablet.active
        acceptedDevices: PointerDevice.TouchScreen
        yAxis.enabled: true
        xAxis.enabled: false
        onTranslationChanged: if (active && translation.y > 50 && !Panel.open)
            Panel.open = true
    }

    // Two topologies, chosen by the profile. capsules/minimal/solid describe a
    // strip of pills and take the BarLayout path unchanged; slabs describes
    // detached surfaces and takes the other.
    Loader {
        id: slabs

        anchors.fill: parent
        active: Sizing.slabbed
        sourceComponent: slabCanvas
    }

    Component {
        id: slabCanvas

        SlabBar {
            // Which way the slabs hang off their edge. Not a preference: when
            // this shell is not primary it sits at the BOTTOM edge beside a live
            // waybar, and slabs pinned to the top of a window that tall would
            // float in the middle of the screen with the bar nowhere near an
            // edge. Growing upward from the bottom is the same design mirrored.
            growDown: root.anchors.top
        }
    }

    Loader {
        anchors.fill: parent
        active: !Sizing.slabbed
        sourceComponent: capsuleRows
    }

    Component {
        id: capsuleRows

        Zoom {
            // Left / centre / right, arranged exactly as the bar profile says.
            BarLayout {
                anchors.left: parent.left
                names: Sizing.modulesLeft
            }

            BarLayout {
                anchors.horizontalCenter: parent.horizontalCenter
                names: Sizing.modulesCenter
            }

            BarLayout {
                anchors.right: parent.right
                names: Sizing.modulesRight
            }
        }
    }
}
