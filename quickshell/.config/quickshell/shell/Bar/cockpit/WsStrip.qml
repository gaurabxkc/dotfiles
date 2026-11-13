import QtQuick
import Quickshell
import Quickshell.Hyprland
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G

// group/workspaces: the numbered pills and the scratchpad pill.
//
// waybar ran eleven copies of waybar-workspace.sh for this, each holding a
// socat on Hyprland's event socket and calling hyprctl and jq on every event.
// The rules are the same ones, bound to Quickshell's own view of Hyprland:
//
//   1..5    always shown: the number when empty, one icon per window otherwise
//   6..10   shown only while occupied or focused
//   special the open scratchpad's glyph, or dimmed for one that holds windows
//           but is stashed
Pill {
    id: root

    padV: Sizing.paddingV

    readonly property int persistent: 5
    readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1

    function iconFor(cls) {
        for (const pair of G.wsIcons) {
            if (new RegExp(pair[0]).test(cls))
                return pair[1];
        }
        return G.wsDefault;
    }

    function classOf(t) {
        if (t.wayland && t.wayland.appId)
            return t.wayland.appId;
        return t.lastIpcObject && t.lastIpcObject["class"] ? t.lastIpcObject["class"] : "";
    }

    function iconsOn(id) {
        const out = [];
        for (const t of Hyprland.toplevels.values) {
            if (t.workspace && t.workspace.id === id)
                out.push(iconFor(classOf(t)));
        }
        return out;
    }

    // The special workspace the focused monitor is showing, without the
    // "special:" prefix. Hyprland announces it; nothing exposes it as a
    // property, so the last announcement is kept here.
    property string shownSpecial: ""

    readonly property var stashed: {
        const out = [];
        for (const ws of Hyprland.workspaces.values) {
            if (ws.name.startsWith("special:") && ws.toplevels.values.length > 0)
                out.push(ws.name.slice(8));
        }
        return out;
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "activespecial")
                root.shownSpecial = event.data.split(",")[0].replace(/^special:/, "");
        }
    }

    Component.onCompleted: {
        const mon = Hyprland.focusedMonitor;
        const sp = mon && mon.lastIpcObject ? mon.lastIpcObject.specialWorkspace : null;
        if (sp && sp.name)
            shownSpecial = sp.name.replace(/^special:/, "");
    }

    component WsPill: Item {
        id: pill

        property var icons: []
        property string label: ""
        // empty | occupied | active | special | stashed
        property string kind: "empty"

        readonly property bool active: kind === "active"
        readonly property color ink: active ? Theme.onPrimary : hover.hovered ? Theme.primary : kind === "occupied" ? Theme.tertiary : kind === "special" ? Theme.tertiaryFixed : Theme.outlineVariant

        signal tapped

        visible: icons.length > 0 || label !== ""
        height: parent.height
        // min-width 20 is the CONTENT box; padding 0 6px (0 8px when active)
        // and margin 0 1px go on top of it.
        implicitWidth: Math.max(20, content.implicitWidth) + (active ? 16 : 12) + 2

        Behavior on implicitWidth {
            NumberAnimation {
                duration: 400
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.25, 0.46, 0.45, 0.94, 1, 1]
            }
        }

        Rectangle {
            x: 1
            width: parent.width - 2
            height: parent.height
            radius: Style.rSmall
            // The active workspace is filled with the theme's accent, as waybar drew
            // it -- the one place the bar keeps a solid accent fill (asked for).
            color: pill.active ? Style.accent : hover.hovered ? Style.s2 : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: 400
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.25, 0.46, 0.45, 0.94, 1, 1]
                }
            }
        }

        Row {
            id: content

            anchors.centerIn: parent
            // The script joined a workspace's icons with U+2009, a thin space.
            spacing: thin.implicitWidth

            Txt {
                visible: pill.icons.length === 0
                text: pill.label
                color: pill.ink
            }

            Repeater {
                model: pill.icons

                Glyph {
                    required property string modelData
                    text: modelData
                    color: pill.ink
                }
            }
        }

        Txt {
            id: thin
            visible: false
            text: "\u2009"
        }

        HoverHandler {
            id: hover
        }

        TapHandler {
            onTapped: pill.tapped()
        }
    }

    Repeater {
        model: 10

        WsPill {
            required property int index
            readonly property int ws: index + 1
            readonly property bool focused: root.activeId === ws

            icons: root.iconsOn(ws)
            label: icons.length === 0 && (ws <= root.persistent || focused) ? String(ws) : ""
            kind: focused ? "active" : icons.length ? "occupied" : "empty"
            onTapped: Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({workspace=" + ws + "})"])
        }
    }

    WsPill {
        readonly property string which: root.shownSpecial || (root.stashed.length ? root.stashed[0] : "")

        icons: which ? [G.scratch[which] || G.scratchDefault] : []
        kind: root.shownSpecial ? "special" : "stashed"
    }
}
