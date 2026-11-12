import QtQuick
import Quickshell
import Quickshell.Widgets
import "root:/Config"

// A tray item's menu, drawn the way GTK drew it for waybar.
//
// Measured off waybar's nm-applet and blueman menus: the GTK theme's window
// colour (@background), square corners, no padding top or bottom, rows on a
// 17px pitch, text at the GTK font size from x 17.5, separators as a single
// hairline in the row gap, disabled entries in a grey. The menu opens with its
// corner at the pointer and flips to stay on screen, which is GTK's
// popup-at-pointer.
//
// Native Qt menus (QsMenuAnchor) also work but come out in the qt6ct style,
// grey and unthemed, so they are not used.
PopupWindow {
    id: root

    property var handle: null          // a QsMenuHandle: the item's menu, or a submenu entry
    property var parentMenu: null      // the TrayMenu this one hangs off, if any
    signal done                        // an entry fired: close the whole chain

    readonly property color ink: Theme.onSurface
    readonly property color inkOff: Qt.rgba(ink.r, ink.g, ink.b, 0.55)
    readonly property real pitch: 17
    readonly property real fontPt: 10

    // Never zero. A popup mapped at 0x0 is a Wayland protocol error, and a
    // protocol error takes the whole shell down with it -- the menu's entries
    // arrive over D-Bus a moment after it is asked for, so the first layout
    // pass really is empty.
    implicitWidth: Math.max(80, Math.ceil(col.widest + 17.5 + 15))
    implicitHeight: Math.max(root.pitch, Math.ceil(col.implicitHeight))

    // Shown once the entries are in, not before.
    property bool pending: false
    readonly property int count: opener.children.values.length
    onCountChanged: if (pending && count > 0) {
        pending = false;
        visible = true;
    }
    // Painted by a Rectangle rather than the window colour: a submenu created
    // through the Loader below came out with no background at all.
    color: "transparent"
    grabFocus: parentMenu === null

    onDone: {
        visible = false;
        if (parentMenu)
            parentMenu.done();
    }

    function popupAt(window, x, y) {
        anchor.window = window;
        anchor.rect.x = x;
        anchor.rect.y = y;
        anchor.rect.width = 1;
        anchor.rect.height = 1;
        if (count > 0) {
            visible = true;
        } else {
            pending = true;
            giveUp.restart();
        }
    }

    // An app whose menu never answers leaves nothing armed behind it.
    Timer {
        id: giveUp
        interval: 2000
        onTriggered: root.pending = false
    }

    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide

    QsMenuOpener {
        id: opener
        menu: root.handle
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
    }

    Column {
        id: col

        property real widest: 0
        width: root.width

        Repeater {
            model: opener.children

            Item {
                id: row

                required property var modelData
                required property int index
                readonly property var entry: modelData
                readonly property bool sep: entry.isSeparator
                readonly property bool on: entry.enabled && !sep

                width: col.width
                // Not 0: a Column drops a zero-height child entirely, line and
                // all. A thousandth of a pixel keeps it while adding nothing.
                height: sep ? 0.001 : root.pitch

                Component.onCompleted: col.widest = Math.max(col.widest, label.implicitWidth + (icon.visible ? 20 : 0))

                // The hairline sits in the gap above the next row and takes no
                // height of its own, as the GTK theme drew it.
                Rectangle {
                    visible: row.sep && row.index < opener.children.values.length - 1
                    x: 0.8
                    y: 0.6
                    width: parent.width - 1.6
                    height: 1 / 1.2
                    color: Theme.surfaceContainerHighest
                }

                Rectangle {
                    anchors.fill: parent
                    visible: !row.sep && row.on && hover.hovered
                    color: Theme.surfaceContainerHigh
                }

                // Check and radio state, in the padding left of the text.
                Text {
                    visible: !row.sep && row.entry.buttonType !== QsMenuButtonType.None && row.entry.checkState === Qt.Checked
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.entry.buttonType === QsMenuButtonType.RadioButton ? "●" : "✓"
                    color: root.ink
                    font.pixelSize: 11
                }

                IconImage {
                    id: icon
                    visible: !row.sep && row.entry.icon !== ""
                    x: 16.7
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 14
                    source: row.entry.icon
                }

                Text {
                    id: label
                    visible: !row.sep
                    x: icon.visible ? 16.7 + 18 : 17.5
                    anchors.verticalCenter: parent.verticalCenter
                    // GTK menu mnemonics: "_Edit" draws as "Edit".
                    text: row.entry.text.replace(/_(.)/g, "$1")
                    color: row.on ? root.ink : root.inkOff
                    font.family: "Segoe UI Variable Static Text"
                    font.pointSize: root.fontPt
                    renderType: Text.QtRendering
                }

                Text {
                    visible: !row.sep && row.entry.hasChildren
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: "›"
                    color: row.on ? root.ink : root.inkOff
                    font.pixelSize: 14
                }

                HoverHandler {
                    id: hover
                    enabled: !row.sep
                    onHoveredChanged: if (hovered && row.on) {
                        if (row.entry.hasChildren)
                            sub.openFor(row);
                        else
                            sub.close();
                    }
                }

                TapHandler {
                    enabled: row.on
                    onTapped: {
                        if (row.entry.hasChildren) {
                            sub.openFor(row);
                        } else {
                            row.entry.triggered();
                            root.done();
                        }
                    }
                }
            }
        }
    }

    // One submenu at a time, beside the row that opened it.
    Loader {
        id: sub

        property var row: null

        function openFor(r) {
            if (row === r && item && item.visible)
                return;
            row = r;
            active = false;
            active = true;
            // Anchored to the whole row, so that when there is no room on
            // the right the flip puts it beside the LEFT edge of the menu
            // rather than on top of it.
            item.anchor.item = r;
            item.anchor.rect.x = 0;
            item.anchor.rect.y = 0;
            item.anchor.rect.width = r.width;
            item.anchor.rect.height = r.height;
            item.anchor.edges = Edges.Top | Edges.Right;
            item.anchor.gravity = Edges.Bottom | Edges.Right;
            item.anchor.adjustment = PopupAdjustment.Flip | PopupAdjustment.Slide;
            if (item.count > 0)
                item.visible = true;
            else
                item.pending = true;
        }

        function close() {
            row = null;
            active = false;
        }

        active: false
        source: "TrayMenu.qml"
        onLoaded: {
            item.parentMenu = root;
            item.handle = row.entry;
        }
    }

    onVisibleChanged: if (!visible)
        sub.close()
}
