import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "root:/Config"

// PROVISIONAL -- phase 1/2 scaffolding.
//
// Anchored to the bottom and excluded from the layout on purpose: waybar still
// owns the top edge and its exclusive zone while the modules are being ported,
// and having both bars on screen at once is the point. It is the reference to
// match, pixel for pixel. Phase 3 flips this to the top, turns the exclusion
// back on, and BarLayout takes over the module arrangement.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    // The namespace the layer rules in hypr/modules/decorations.lua target.
    WlrLayershell.namespace: "quickshell:bar"

    anchors {
        left: true
        right: true
        bottom: true
    }

    // Replaces modules/waybar-special-fullscreen.lua entirely -- 85 lines that
    // probed the waybar layer namespace and fired `pkill -SIGUSR1 waybar`,
    // because waybar had no way to hide itself when a SPECIAL workspace held a
    // fullscreen window. Here the same state is a property binding.
    readonly property bool specialFullscreen: {
        const mon = Hyprland.monitorFor(root.screen);
        if (!mon)
            return false;
        for (const ws of Hyprland.workspaces.values) {
            // Special workspaces carry negative ids.
            if (ws.id < 0 && ws.hasFullscreen && ws.monitor === mon)
                return true;
        }
        return false;
    }

    visible: !specialFullscreen

    implicitHeight: Sizing.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // Left / centre / right, arranged exactly as the bar profile says.
    BarLayout {
        anchors.left: parent.left
        anchors.leftMargin: Sizing.marginH
        anchors.verticalCenter: parent.verticalCenter
        names: Sizing.modulesLeft
    }

    BarLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        names: Sizing.modulesCenter
    }

    BarLayout {
        anchors.right: parent.right
        anchors.rightMargin: Sizing.marginH
        anchors.verticalCenter: parent.verticalCenter
        names: Sizing.modulesRight
    }
}
