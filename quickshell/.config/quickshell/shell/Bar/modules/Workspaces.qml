import QtQuick
import Quickshell
import Quickshell.Hyprland
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// The workspace strip.
//
// Geometry and colour follow tokens/workspace.css exactly: 32px minimum, 16px
// radius, tertiary text, and an active pill that widens to 12px of padding and
// flips to primary/on_primary. The 0.4s cubic-bezier transition is reproduced
// as a Behavior, which is what makes the active pill grow rather than jump.
//
// Two things waybar could not do and this does for free: the window icons come
// from the workspace's own toplevel list rather than a string template, so they
// update the instant a window moves; and an empty persistent workspace is a
// real object here, not a config entry that has to be declared.
Row {
    id: root

    // waybar's persistent-workspaces: {"*": 5}
    readonly property int persistent: 5

    spacing: 4

    // Live workspaces merged with the persistent range. Special workspaces have
    // negative ids -- they are kept (show-special was on) but sorted after the
    // numbered ones rather than in front of them, which is where a raw sort by
    // id would put -99.
    readonly property var entries: {
        const live = Hyprland.workspaces.values;
        const byId = {};
        for (const w of live)
            byId[w.id] = w;

        const out = [];
        for (let i = 1; i <= persistent; i++)
            out.push({ id: i, ws: byId[i] || null });
        for (const w of live) {
            if (w.id > persistent)
                out.push({ id: w.id, ws: w });
        }
        out.sort((a, b) => a.id - b.id);
        for (const w of live) {
            if (w.id < 0)
                out.push({ id: w.id, ws: w });
        }
        return out;
    }

    Repeater {
        model: root.entries

        Rectangle {
            id: button

            required property var modelData
            readonly property var ws: modelData.ws
            readonly property bool special: modelData.id < 0
            readonly property bool occupied: ws && ws.toplevels.values.length > 0
            readonly property bool isActive: ws ? ws.focused : false
            readonly property bool urgent: ws ? ws.urgent : false

            implicitWidth: Math.max(32, content.implicitWidth + (isActive ? 24 : 8))
            implicitHeight: content.implicitHeight + 2
            radius: Sizing.workspaceRadius
            color: isActive ? Theme.primary : hover.hovered ? Theme.surfaceContainerHighest : "transparent"

            // 0.4s cubic-bezier(0.25, 0.46, 0.45, 0.94) -- easeOutQuad, from the
            // stylesheet. Kept because the widening active pill is most of the
            // strip's character.
            Behavior on implicitWidth {
                NumberAnimation {
                    duration: 400
                    easing.type: Easing.Bezier
                    easing.bezierCurve: [0.25, 0.46, 0.45, 0.94, 1, 1]
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: 400
                }
            }

            Row {
                id: content
                anchors.centerIn: parent
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: button.special ? Icons.wsSpecial : button.isActive ? Icons.wsActive : button.occupied ? Icons.wsDefault : Icons.wsEmpty
                    font.family: Fonts.symbols
                    font.pointSize: Fonts.size
                    color: button.isActive ? Theme.onPrimary : button.urgent ? Theme.errorContainer : button.special ? Theme.tertiaryFixed : button.occupied ? Theme.tertiary : Theme.outlineVariant
                }

                // One glyph per window, keyed on class. waybar rebuilt this from
                // a format string on every repaint; here each icon is bound to
                // its own toplevel and moves when the window does.
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    visible: button.occupied

                    Repeater {
                        model: button.ws ? button.ws.toplevels : null

                        Text {
                            required property var modelData
                            readonly property string cls: modelData.lastIpcObject ? (modelData.lastIpcObject.class || "") : ""
                            text: Icons.windows[cls] || Icons.windowDefault
                            font.family: Fonts.symbols
                            font.pointSize: Fonts.sizeSmall
                            color: button.isActive ? Theme.onPrimary : Theme.tertiary
                        }
                    }
                }
            }

            HoverHandler {
                id: hover
            }

            TapHandler {
                onTapped: {
                    if (button.ws)
                        button.ws.activate();
                    else
                        Hyprland.dispatch("workspace " + modelData.id);
                }
            }
        }
    }
}
