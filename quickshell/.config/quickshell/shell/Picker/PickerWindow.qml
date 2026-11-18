import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The launcher and every menu: one window in the shell's Style.
//
// A search field and a list, 660 wide, 120px under the bar -- the size and
// place rofi's Spotlight had -- drawn with Style's surfaces, corners, type
// and accent-bar selection so it matches the bar, panel and menus.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Picker.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0

    // Kept mapped through the closing animation.
    property real shownness: Picker.open ? 1 : 0
    Behavior on shownness {
        enabled: Extras.pickerAnimation
        NumberAnimation {
            duration: Style.fast
            easing.type: Easing.OutCubic
        }
    }
    visible: Picker.open || shownness > 0.01

    readonly property int visibleRows: 7
    readonly property real rowH: 40

    // Tablet mode turns the app launcher into a grid of big icons: a finger
    // picks a target, it does not read down a list. Menus stay lists.
    readonly property bool grid: Tablet.active && Picker.mode === "drun"
    readonly property int gridCols: 5
    readonly property int gridRows: 4
    readonly property real cellH: 112

    // The clipboard gets a preview beside the list (Extras.clipThumbnails):
    // the copied image, or the whole of a long text.
    readonly property bool previewing: Picker.mode === "clip" && Extras.clipThumbnails
    readonly property real previewW: previewing ? 300 : 0
    readonly property var currentRow: Picker.shown[Picker.current] || null

    // A click outside closes it, as rofi did.
    TapHandler {
        onTapped: Picker.cancel()
    }

    // Finger-sized in tablet mode; see Widgets/Zoom.qml.
    Zoom {
        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            offset.y: 4
            blur: 18
            color: Style.shadow
            opacity: card.opacity
            scale: card.scale
        }

        Rectangle {
            id: card

            // Always centred, the clipboard included; its preview hangs off the
            // right-hand side rather than pushing the list left.
            x: Math.round((parent.width - width) / 2)
            y: 120
            width: 660
            height: column.implicitHeight + 16
            radius: Style.rLarge
            color: Style.s0
            border.width: Style.outlineWidth
            border.color: Style.outline
            opacity: root.shownness
            scale: Extras.pickerAnimation ? 0.97 + 0.03 * root.shownness : 1
            transformOrigin: Item.Top

            // Swallow clicks so they do not reach the close-on-outside handler.
            TapHandler {}

            Column {
                id: column

                x: 8
                y: 8
                width: parent.width - 16
                spacing: 4

                // --- the search field ------------------------------------------
                Rectangle {
                    width: parent.width
                    height: 44
                    radius: Style.rMedium
                    color: Style.s1

                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: Picker.password ? "\u{F033E}" : Picker.mode === "run" ? "\u{F018D}" : "\u{F0349}"
                        font.family: Style.symbols
                        font.pixelSize: 16
                        color: Style.inkDim
                        renderType: Text.QtRendering
                    }

                    TextInput {
                        id: input

                        x: 42
                        width: parent.width - 56
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Style.font
                        font.pixelSize: Style.title
                        color: Style.ink
                        selectionColor: Style.onFill
                        selectedTextColor: Style.ink
                        renderType: Text.QtRendering
                        clip: true
                        echoMode: Picker.password ? TextInput.Password : TextInput.Normal
                        focus: Picker.open
                        onTextEdited: Picker.query = text

                        Connections {
                            target: Picker
                            function onOpened() {
                                input.text = "";
                                input.forceActiveFocus();
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: input.text === ""
                            text: Picker.password ? "Password" : Picker.mode === "run" ? "Run a command" : "Search"
                            font: input.font
                            color: Style.inkDim
                            renderType: Text.QtRendering
                        }

                        Keys.onPressed: event => {
                            const ctrl = event.modifiers & Qt.ControlModifier;
                            if (event.key === Qt.Key_Escape) {
                                Picker.cancel();
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                Picker.accept();
                            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N))) {
                                Picker.move(1);
                            } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P))) {
                                Picker.move(-1);
                            } else if (event.key === Qt.Key_PageDown) {
                                Picker.current = Math.min(Picker.shown.length - 1, Picker.current + root.visibleRows);
                            } else if (event.key === Qt.Key_PageUp) {
                                Picker.current = Math.max(0, Picker.current - root.visibleRows);
                            } else {
                                return;
                            }
                            event.accepted = true;
                        }
                    }
                }

                // --- the list -----------------------------------------------------
                ListView {
                    id: list

                    visible: count > 0 && !root.grid
                    width: parent.width
                    height: !visible ? 0 : Math.min(count, root.visibleRows) * root.rowH + (count > 0 ? 4 : 0)
                    topMargin: 4
                    clip: true
                    interactive: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: Picker.open ? Picker.shown : []
                    currentIndex: Picker.current
                    highlightMoveDuration: 0
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                    delegate: Item {
                        id: row

                        required property var modelData
                        required property int index
                        readonly property bool sel: index === Picker.current
                        readonly property bool hasIcon: !!modelData.icon
                        readonly property bool hasGlyph: !!modelData.glyph

                        width: list.width
                        height: root.rowH

                        // Selection: the raised row with the accent bar.
                        Rectangle {
                            anchors.fill: parent
                            anchors.topMargin: 2
                            anchors.bottomMargin: 2
                            radius: Style.rSmall
                            color: row.sel ? Style.menuFill : hover.hovered ? Style.s1 : "transparent"

                            Rectangle {
                                visible: false
                                x: 4
                                anchors.verticalCenter: parent.verticalCenter
                                width: Style.selectBarWidth
                                height: parent.height - 14
                                radius: width / 2
                                color: Style.selectBar
                            }
                        }

                        // Clipboard images: a small crop of the picture itself.
                        ClippingRectangle {
                            visible: row.hasIcon && Picker.mode === "clip"
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28
                            height: 22
                            radius: 4
                            color: Style.s1
                            Image {
                                anchors.fill: parent
                                source: row.hasIcon && Picker.mode === "clip" ? "file://" + row.modelData.icon : ""
                                sourceSize: Qt.size(84, 66)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }

                        IconImage {
                            visible: row.hasIcon && Picker.mode !== "clip"
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 20
                            source: !row.hasIcon || Picker.mode === "clip" ? "" : String(row.modelData.icon).startsWith("/") ? "file://" + row.modelData.icon : Quickshell.iconPath(row.modelData.icon, true)
                        }

                        Text {
                            visible: row.hasGlyph
                            x: 15
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.glyph || ""
                            font.family: Style.symbols
                            font.pixelSize: 16
                            color: row.sel ? Style.menuInk : Style.accent
                            renderType: Text.QtRendering
                        }

                        Txt {
                            x: row.hasIcon || row.hasGlyph ? 44 : 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.text
                            px: Style.body
                            color: row.sel ? Style.menuInk : Style.ink
                            wrapWidth: list.width - x - (hint.visible ? hint.implicitWidth + 30 : 14)
                            maxLines: 1
                        }

                        Txt {
                            id: hint
                            visible: !!row.modelData.hint
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.hint || ""
                            px: Style.small
                            color: row.sel ? Style.a(Style.menuInk, 0.7) : Style.inkDim
                        }

                        HoverHandler {
                            id: hover
                        }

                        // One click picks it -- rofi wanted a double click.
                        TapHandler {
                            onTapped: {
                                Picker.current = row.index;
                                Picker.accept();
                            }
                        }
                    }
                }

                // --- the grid (tablet mode, apps only) -----------------------------
                GridView {
                    id: cells

                    visible: root.grid && count > 0
                    width: parent.width
                    height: !visible ? 0 : Math.min(Math.ceil(count / root.gridCols), root.gridRows) * root.cellH + 8
                    topMargin: 8
                    cellWidth: Math.floor(width / root.gridCols)
                    cellHeight: root.cellH
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: Picker.open && root.grid ? Picker.shown : []
                    currentIndex: Picker.current
                    highlightMoveDuration: 0
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

                    delegate: Item {
                        id: cell

                        required property var modelData
                        required property int index
                        readonly property bool sel: index === Picker.current

                        width: cells.cellWidth
                        height: cells.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: Style.rMedium
                            color: tap.pressed ? Style.s3 : cell.sel ? Style.s2 : "transparent"
                            border.width: cell.sel ? Style.outlineWidth : 0
                            border.color: Style.accent
                        }

                        IconImage {
                            id: icon
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 16
                            implicitSize: 48
                            source: !cell.modelData.icon ? Quickshell.iconPath("application-x-executable", true) : String(cell.modelData.icon).startsWith("/") ? "file://" + cell.modelData.icon : Quickshell.iconPath(cell.modelData.icon, true)
                        }

                        Txt {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: icon.y + 48 + 10
                            text: cell.modelData.text
                            px: Style.small
                            color: Style.ink
                            wrapWidth: cell.width - 16
                            maxLines: 1
                        }

                        TapHandler {
                            id: tap
                            onTapped: {
                                Picker.current = cell.index;
                                Picker.accept();
                            }
                        }
                    }
                }
            }
        }

        // --- the clipboard preview ---------------------------------------------
        RectangularShadow {
            anchors.fill: preview
            visible: preview.visible
            radius: preview.radius
            offset.y: 4
            blur: 18
            color: Style.shadow
            opacity: preview.opacity
        }

        Rectangle {
            id: preview

            visible: root.previewing && root.currentRow !== null
            x: card.x + card.width + 10
            y: card.y
            width: root.previewW
            height: card.height
            radius: Style.rLarge
            color: Style.s0
            border.width: Style.outlineWidth
            border.color: Style.outline
            opacity: root.shownness

            TapHandler {}

            Image {
                anchors.fill: parent
                anchors.margins: 12
                visible: root.previewing && !!(root.currentRow && root.currentRow.icon)
                source: root.previewing && root.currentRow && root.currentRow.icon ? "file://" + root.currentRow.icon : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
            }

            Txt {
                x: 14
                y: 14
                visible: !!(root.currentRow && !root.currentRow.icon)
                text: root.currentRow ? root.currentRow.text : ""
                family: Style.mono
                px: Style.small
                color: Style.inkSoft
                wrapWidth: preview.width - 28
                maxLines: Math.max(1, Math.floor((preview.height - 28) / 17))
            }
        }
    }
}
