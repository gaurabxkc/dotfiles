import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "root:/Config"

// Where the bar sits depends on whether it is the shell the session booted.
//
// Primary: the profile's edge (top), with a real exclusive zone, because waybar
// is not running and windows must not tile underneath it.
//
// Not primary: the bottom edge with no exclusive zone, so it can run beside a
// live waybar without either fighting for the top edge or stealing space from
// the desktop. Both bars on screen at once is how the port was checked against
// the thing it replaces.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    // The namespace the layer rules in hypr/modules/decorations.lua target.
    WlrLayershell.namespace: "quickshell:bar"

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
    exclusionMode: Shell.primary ? ExclusionMode.Auto : ExclusionMode.Ignore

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
