import QtQuick
import Quickshell
import Quickshell.Hyprland
import "root:/Config"
import "root:/lib/Icons.js" as Icons

// Workspaces as a ruler rather than a row of pills.
//
// The capsule bar drew every workspace as a 32px button carrying a glyph, so an
// empty workspace and a busy one differed only in colour and cost the same
// width. Here a workspace is a segment whose LENGTH is what it has in it: a
// short faint tick when empty, longer when occupied, and the focused one opens
// out to hold its window glyphs. Five idle workspaces read as five ticks
// instead of five buttons, which is most of what makes the slab short at rest.
//
// The two things Bar/modules/Workspaces.qml gained over waybar are kept, since
// they are the reason that file exists: the window glyphs come from the
// workspace's own live toplevel list rather than a format string, so they move
// the instant a window does; and a persistent-but-empty workspace is a real
// object here rather than a config entry that has to be declared.
Row {
    id: root

    // waybar's persistent-workspaces: {"*": 5}
    readonly property int persistent: 5

    spacing: 6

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
        // Special workspaces carry negative ids. Kept, but sorted after the
        // numbered ones rather than in front of them, which is where a raw sort
        // by id would put -99.
        for (const w of live) {
            if (w.id < 0)
                out.push({ id: w.id, ws: w });
        }
        return out;
    }

    Repeater {
        model: root.entries

        Item {
            id: seg

            required property var modelData
            readonly property var ws: modelData.ws
            readonly property bool special: modelData.id < 0
            readonly property bool occupied: ws && ws.toplevels.values.length > 0
            readonly property bool isActive: ws ? ws.focused : false
            readonly property bool urgent: ws ? ws.urgent : false

            anchors.verticalCenter: parent ? parent.verticalCenter : undefined

            // The three lengths are the whole idea, so they are named rather
            // than inlined: a tick, a longer tick, and whatever the focused
            // workspace's contents need.
            implicitWidth: isActive ? Math.max(18, glyphs.implicitWidth + 14) : occupied ? 14 : 7
            implicitHeight: 5

            Behavior on implicitWidth {
                NumberAnimation {
                    duration: 400
                    easing.type: Easing.Bezier
                    easing.bezierCurve: [0.25, 0.46, 0.45, 0.94, 1, 1]
                }
            }

            Rectangle {
                id: track

                anchors.fill: parent
                radius: height / 2
                color: seg.urgent ? Theme.error : seg.isActive ? Theme.primary : seg.special ? Theme.tertiaryFixed : seg.occupied ? Theme.tertiary : Theme.outlineVariant
                opacity: segHover.hovered && !seg.isActive ? 1.0 : seg.occupied || seg.isActive || seg.special ? 0.9 : 0.55

                Behavior on color {
                    ColorAnimation {
                        duration: 400
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }
                }
            }

            // The focused workspace's windows, drawn above the segment so the
            // segment itself stays a clean bar. One glyph per toplevel, each
            // bound to its own window.
            Row {
                id: glyphs

                anchors.bottom: track.top
                anchors.bottomMargin: 3
                anchors.horizontalCenter: track.horizontalCenter
                spacing: 3
                visible: seg.isActive && seg.occupied
                opacity: visible ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                    }
                }

                Repeater {
                    model: seg.ws ? seg.ws.toplevels : null

                    Text {
                        required property var modelData
                        readonly property string cls: modelData.lastIpcObject ? (modelData.lastIpcObject.class || "") : ""

                        text: Icons.windowIcon(cls)
                        font.family: Fonts.symbols
                        font.pointSize: Fonts.sizeSmall
                        color: Theme.onSurfaceVariant
                    }
                }
            }

            // The hit area is the segment plus the air around it -- a 5px-tall
            // 7px-wide tick is not a click target, and the ruler is meant to be
            // clickable the way the buttons it replaced were.
            Item {
                anchors.centerIn: track
                width: parent.width + 6
                height: Sizing.height

                HoverHandler {
                    id: segHover
                }

                TapHandler {
                    onTapped: {
                        if (seg.ws)
                            seg.ws.activate();
                        else
                            Hyprland.dispatch("workspace " + seg.modelData.id);
                    }
                }
            }
        }
    }
}
