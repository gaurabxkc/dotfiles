import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The overview: every workspace along the top, the chosen workspace's windows
// as live previews below, an Apps button at the bottom.
//
//   tap a window            go to it
//   tap its x / flick it up close it
//   drag it onto a workspace move it there
//   tap a workspace         show its windows; tap again to go there
//   tap empty space, Esc    close the overview
//
// Previews are ScreencopyViews of the Hyprland toplevels: live for the
// workspace being shown, one still frame for the strip of workspaces.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Overview.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    property real shownness: Overview.open ? 1 : 0
    Behavior on shownness {
        NumberAnimation {
            duration: Style.mid
            easing.type: Easing.OutCubic
        }
    }
    visible: Overview.open || shownness > 0.01

    readonly property var mon: Hyprland.monitorFor(root.screen)
    readonly property real monW: mon ? mon.width / mon.scale : width
    readonly property real monH: mon ? mon.height / mon.scale : height
    readonly property real monX: mon ? mon.x : 0
    readonly property real monY: mon ? mon.y : 0
    readonly property bool portrait: height > width

    // Occupied workspaces, plus the next free number as "new".
    readonly property var workspaces: {
        const ids = Hyprland.workspaces.values.filter(w => w.id > 0 && (!w.monitor || w.monitor === root.mon)).map(w => w.id).sort((a, b) => a - b);
        let free = 1;
        while (ids.indexOf(free) !== -1)
            free++;
        return ids.concat([free]);
    }

    function windowsOn(ws) {
        return Hyprland.toplevels.values.filter(t => t.workspace && t.workspace.id === ws && t.lastIpcObject && t.lastIpcObject.mapped !== false);
    }
    readonly property var shown: Overview.open ? windowsOn(Overview.workspace) : []

    function iconFor(t) {
        const cls = t.lastIpcObject ? t.lastIpcObject["class"] || "" : "";
        const e = cls ? DesktopEntries.heuristicLookup(cls) : null;
        return Quickshell.iconPath(e && e.icon ? e.icon : cls, "application-x-executable");
    }

    // Where a dragged window is over, if anywhere: a workspace id or -1.
    property int dropTarget: -1

    Item {
        anchors.fill: parent
        focus: Overview.open
        Keys.onEscapePressed: Overview.hide()
    }

    // --- backdrop ------------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        color: Style.a(Theme.surface, 0.92)
        opacity: root.shownness

        TapHandler {
            onTapped: Overview.hide()
        }
        // A swipe up on the empty backdrop opens the app grid, as a second
        // swipe up does on a phone.
        DragHandler {
            target: null
            yAxis.enabled: true
            xAxis.enabled: false
            onActiveChanged: if (!active && translation.y < -120) {
                Overview.hide();
                Picker.show("drun");
            }
        }
    }

    Item {
        id: stage
        anchors.fill: parent
        opacity: root.shownness
        scale: 0.97 + 0.03 * root.shownness

        // --- workspaces ----------------------------------------------------------
        Flickable {
            id: strip

            readonly property real thumbH: root.portrait ? 96 : 110
            readonly property real thumbW: thumbH * root.monW / root.monH

            x: Math.max(24, (parent.width - row.implicitWidth) / 2)
            y: 28
            width: Math.min(row.implicitWidth, parent.width - 48)
            height: thumbH + 30
            contentWidth: row.implicitWidth
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Row {
                id: row
                spacing: 14

                Repeater {
                    model: root.workspaces

                    Item {
                        id: ws

                        required property int modelData
                        readonly property bool isNew: modelData === root.workspaces[root.workspaces.length - 1]
                        readonly property bool showing: Overview.workspace === modelData
                        readonly property bool target: root.dropTarget === modelData

                        width: strip.thumbW
                        height: strip.thumbH + 30

                        Rectangle {
                            id: thumb
                            width: parent.width
                            height: strip.thumbH
                            radius: Style.rMedium
                            color: Style.s1
                            border.width: ws.target || ws.showing ? 2 : Style.outlineWidth
                            border.color: ws.target || ws.showing ? Style.accent : Style.outline
                            clip: true

                            // Miniature windows at their real positions.
                            Repeater {
                                model: Overview.open && !ws.isNew ? root.windowsOn(ws.modelData) : []

                                Item {
                                    required property var modelData
                                    readonly property var ipc: modelData.lastIpcObject
                                    readonly property real s: thumb.width / root.monW

                                    x: ((ipc.at ? ipc.at[0] : 0) - root.monX) * s
                                    y: ((ipc.at ? ipc.at[1] : 0) - root.monY) * s
                                    width: (ipc.size ? ipc.size[0] : 0) * s
                                    height: (ipc.size ? ipc.size[1] : 0) * s

                                    ScreencopyView {
                                        anchors.fill: parent
                                        captureSource: Overview.open ? modelData.wayland : null
                                        live: false
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        color: "transparent"
                                        radius: 3
                                        border.width: 1
                                        border.color: Style.outline
                                    }
                                }
                            }

                            Glyph {
                                visible: ws.isNew
                                anchors.centerIn: parent
                                text: "\u{F0415}"
                                pt: 18
                                color: Style.inkSoft
                            }
                        }

                        Txt {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: strip.thumbH + 8
                            text: ws.isNew ? "New" : String(ws.modelData)
                            px: Style.small
                            weight: ws.showing ? Style.strong : Style.regular
                            color: ws.showing ? Style.accent : Style.inkSoft
                        }

                        TapHandler {
                            onTapped: {
                                if (ws.showing || ws.isNew)
                                    Overview.goTo(ws.modelData);
                                else
                                    Overview.workspace = ws.modelData;
                            }
                        }
                    }
                }
            }
        }

        // --- the shown workspace's windows -----------------------------------------
        Item {
            id: area

            x: 32
            y: strip.y + strip.height + 24
            width: parent.width - 64
            height: apps.y - y - 24

            readonly property int n: root.shown.length
            readonly property int cols: n <= 1 ? 1 : root.portrait ? (n <= 4 ? 1 + (n > 2 ? 1 : 0) : 2) : Math.ceil(Math.sqrt(n))
            readonly property int rows: Math.max(1, Math.ceil(n / cols))
            readonly property real gap: 22
            readonly property real cellW: (width - gap * (cols - 1)) / cols
            readonly property real cellH: (height - gap * (rows - 1)) / rows

            Txt {
                visible: area.n === 0
                anchors.centerIn: parent
                text: "No windows on workspace " + Overview.workspace
                px: Style.title
                color: Style.inkSoft
            }

            Repeater {
                model: root.shown

                Item {
                    id: card

                    required property var modelData
                    required property int index
                    readonly property var ipc: modelData.lastIpcObject || {}
                    readonly property real aspect: ipc.size && ipc.size[1] > 0 ? ipc.size[0] / ipc.size[1] : 16 / 10
                    readonly property int col: index % area.cols
                    readonly property int rowNo: Math.floor(index / area.cols)
                    // Room for the title above the preview.
                    readonly property real headH: 40
                    readonly property real fitW: Math.min(area.cellW, (area.cellH - headH) * aspect)

                    width: fitW
                    height: fitW / aspect + headH
                    x: col * (area.cellW + area.gap) + (area.cellW - width) / 2 + drag.dx
                    y: rowNo * (area.cellH + area.gap) + (area.cellH - height) / 2 + drag.dy
                    z: drag.active ? 10 : 0
                    scale: drag.active ? 0.9 : tap.pressed ? 0.97 : 1
                    opacity: drag.dy < 0 ? Math.max(0.2, 1 + drag.dy / 300) : 1
                    Behavior on scale {
                        NumberAnimation {
                            duration: Style.fast
                        }
                    }

                    Row {
                        id: head
                        height: card.headH
                        width: parent.width
                        spacing: 8

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 22
                            source: root.iconFor(card.modelData)
                        }
                        Txt {
                            anchors.verticalCenter: parent.verticalCenter
                            text: card.modelData.title || card.ipc["class"] || ""
                            px: Style.body
                            color: Style.ink
                            wrapWidth: card.width - 22 - 8 - 52
                            maxLines: 1
                        }
                    }

                    // Close: 40px, a fingertip.
                    Rectangle {
                        anchors.right: parent.right
                        y: 0
                        width: 34
                        height: 34
                        radius: 17
                        color: closeTap.pressed ? Style.danger : Style.s2
                        border.width: Style.outlineWidth
                        border.color: Style.outline
                        Glyph {
                            anchors.centerIn: parent
                            text: "\u{F0156}"
                            pt: 11
                            color: closeTap.pressed ? Style.menuInk : Style.ink
                        }
                        TapHandler {
                            id: closeTap
                            margin: 6
                            onTapped: Overview.closeWindow(card.modelData.address)
                        }
                    }

                    ClippingRectangle {
                        y: card.headH
                        width: parent.width
                        height: parent.height - card.headH
                        radius: Style.rMedium
                        color: Style.s1
                        border.width: Style.outlineWidth
                        border.color: Style.outline

                        ScreencopyView {
                            id: live
                            anchors.fill: parent
                            captureSource: Overview.open ? card.modelData.wayland : null
                            live: true
                        }

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 64
                            visible: !live.hasContent
                            source: root.iconFor(card.modelData)
                        }
                    }

                    TapHandler {
                        id: tap
                        onTapped: Overview.focusWindow(card.modelData.address)
                    }

                    // Drag to a workspace to move it; flick up to close it.
                    DragHandler {
                        id: dragH
                        target: null
                        dragThreshold: 10
                        onTranslationChanged: {
                            drag.dx = translation.x;
                            drag.dy = translation.y;
                            const p = card.mapToItem(row, centroid.position.x, centroid.position.y);
                            const hit = row.childAt(p.x, p.y);
                            root.dropTarget = hit && hit.modelData !== undefined && hit.modelData !== Overview.workspace ? hit.modelData : -1;
                        }
                        onActiveChanged: {
                            drag.active = active;
                            if (active)
                                return;
                            if (root.dropTarget !== -1) {
                                Overview.moveWindow(card.modelData.address, root.dropTarget);
                            } else if (drag.dy < -Math.min(240, card.height * 0.45)) {
                                Overview.closeWindow(card.modelData.address);
                            }
                            root.dropTarget = -1;
                            drag.dx = 0;
                            drag.dy = 0;
                        }
                    }

                    QtObject {
                        id: drag
                        property bool active: false
                        property real dx: 0
                        property real dy: 0
                    }
                }
            }
        }

        // --- apps -------------------------------------------------------------------
        Rectangle {
            id: apps

            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - 28
            width: appsRow.implicitWidth + 40
            height: 52
            radius: 26
            color: appsTap.pressed ? Style.accent : Style.s1
            border.width: Style.outlineWidth
            border.color: Style.outline

            Row {
                id: appsRow
                anchors.centerIn: parent
                spacing: 10
                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u{F003B}"
                    pt: 14
                    color: appsTap.pressed ? Style.menuInk : Style.ink
                }
                Txt {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Apps"
                    px: Style.body
                    weight: Style.strong
                    color: appsTap.pressed ? Style.menuInk : Style.ink
                }
            }

            TapHandler {
                id: appsTap
                onTapped: {
                    Overview.hide();
                    Picker.show("drun");
                }
            }
        }
    }
}
