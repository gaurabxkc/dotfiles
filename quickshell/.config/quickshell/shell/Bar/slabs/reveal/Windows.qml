import QtQuick
import Quickshell.Hyprland
import "root:/Config"
import "root:/lib/Icons.js" as Icons

// What is open on the focused workspace.
//
// The ruler above shows one glyph per window and nothing else -- it has room
// for a mark, not a name. This is where the names are, and it is the reason the
// ruler can stay as short as it is.
Column {
    id: root

    spacing: 2

    readonly property var focused: {
        for (const w of Hyprland.workspaces.values) {
            if (w.focused)
                return w;
        }
        return null;
    }

    readonly property var toplevels: focused ? focused.toplevels.values : []

    // An empty workspace has nothing to reveal, so the slab does not open at
    // all -- Slab measures this and reports hasReveal false.
    readonly property bool present: toplevels.length > 0

    visible: present

    Repeater {
        model: root.toplevels

        Rectangle {
            id: entry

            required property var modelData
            readonly property string cls: modelData.lastIpcObject ? (modelData.lastIpcObject.class || "") : ""

            implicitWidth: Math.max(190, line.implicitWidth + 20)
            implicitHeight: line.implicitHeight + 10
            radius: 8
            color: entryHover.hovered ? Theme.surfaceContainerHighest : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }

            Row {
                id: line

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 10
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Icons.windowIcon(entry.cls)
                    font.family: Fonts.symbols
                    font.pointSize: Fonts.size
                    color: entry.modelData.activated ? Theme.primary : Theme.secondaryFixedDim
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        const t = entry.modelData.title || entry.cls || "Untitled";
                        return t.length > 34 ? t.substring(0, 33) + "…" : t;
                    }
                    color: entry.modelData.activated ? Theme.onSurface : Theme.onSurfaceVariant
                    font.family: Fonts.ui
                    font.pointSize: Fonts.sizeSmall
                    font.weight: Fonts.weight
                }
            }

            HoverHandler {
                id: entryHover
            }

            TapHandler {
                onTapped: {
                    // The address property is documented as hexadecimal but not
                    // as prefixed, while hyprctl reports it with 0x. Normalise
                    // rather than depend on which one this build gives.
                    const a = String(entry.modelData.address || "");
                    if (a)
                        Hyprland.dispatch("focuswindow address:" + (a.startsWith("0x") ? a : "0x" + a));
                }
            }
        }
    }
}
