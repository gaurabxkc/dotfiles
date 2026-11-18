import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import "root:/Config"
import "root:/Services"

// A tray item's menu, in the shell's Style: a window surface with the
// outline, 30px rows, and the accent-bar selection. (Before Style it copied
// GTK's look for waybar; the measurements are in git history.)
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

    readonly property color ink: Style.ink
    readonly property color inkOff: Style.inkDim
    readonly property real pitch: Tablet.active ? 42 : 30
    readonly property real fontPx: Style.body

    // Never zero. A popup mapped at 0x0 is a Wayland protocol error, and a
    // protocol error takes the whole shell down with it -- the menu's entries
    // arrive over D-Bus a moment after it is asked for, so the first layout
    // pass really is empty.
    implicitWidth: Math.max(140, Math.ceil(col.widest + 20 + 24 + 12))
    implicitHeight: Math.max(root.pitch, Math.ceil(col.implicitHeight + 12))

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
        radius: Style.rMedium
        color: Style.s0
        border.width: Style.outlineWidth
        border.color: Style.outline
    }

    Column {
        id: col
        x: 6
        y: 6

        property real widest: 0
        width: root.width - 12

        Repeater {
            model: opener.children

            Item {
                id: row

                required property var modelData
                required property int index
                readonly property var entry: modelData
                readonly property bool sep: entry.isSeparator
                readonly property bool on: entry.enabled && !sep
                // The row under the pointer, drawn in the menu fill.
                readonly property bool lit: on && hover.hovered

                width: col.width
                height: sep ? 9 : root.pitch

                Component.onCompleted: col.widest = Math.max(col.widest, label.implicitWidth + (icon.visible ? 20 : 0))

                // The hairline sits in the gap above the next row and takes no
                // height of its own, as the GTK theme drew it.
                Rectangle {
                    visible: row.sep && row.index < opener.children.values.length - 1
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 20
                    height: 1
                    color: Style.outline
                }

                // Selection: Style's raised row with the accent bar.
                Rectangle {
                    anchors.fill: parent
                    visible: !row.sep && row.on && hover.hovered
                    radius: Style.rSmall
                    color: Style.menuFill

                    Rectangle {
                        x: 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: Style.selectBarWidth
                        height: parent.height - 14
                        radius: width / 2
                        visible: false
                        color: Style.selectBar
                    }
                }

                // Check and radio state, in the padding left of the text.
                Text {
                    visible: !row.sep && row.entry.buttonType !== QsMenuButtonType.None && row.entry.checkState === Qt.Checked
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.entry.buttonType === QsMenuButtonType.RadioButton ? "●" : "✓"
                    color: root.ink
                    font.pixelSize: 11
                }

                IconImage {
                    id: icon
                    visible: !row.sep && row.entry.icon !== ""
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 16
                    source: row.entry.icon
                    // Symbolic icons ship dark grey for GTK to tint; tint
                    // them in the text colour, as GTK did. Colour icons
                    // (a headset, an app logo) are left alone.
                    layer.enabled: String(row.entry.icon).indexOf("-symbolic") !== -1
                    layer.effect: MultiEffect {
                        colorization: 1
                        colorizationColor: row.lit ? Style.menuInk : row.on ? root.ink : root.inkOff
                        brightness: 1
                    }
                }

                Text {
                    id: label
                    visible: !row.sep
                    x: icon.visible ? 14 + 24 : 14
                    anchors.verticalCenter: parent.verticalCenter
                    // GTK menu mnemonics: "_Edit" draws as "Edit".
                    text: row.entry.text.replace(/_(.)/g, "$1")
                    color: row.lit ? Style.menuInk : row.on ? root.ink : root.inkOff
                    font.family: Style.font
                    font.pixelSize: Math.round(root.fontPx)
                    renderType: Text.QtRendering
                }

                Text {
                    visible: !row.sep && row.entry.hasChildren
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: "›"
                    color: row.lit ? Style.menuInk : row.on ? root.ink : root.inkOff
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
