import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "root:/Config"
import "../lib/Fuzzy.js" as Fuzzy

// The one list UI: launcher, run dialog, clipboard, power menu and the desk-*
// menus, all the same component over a different item array.
//
// Deliberately not a transcription of the rofi theme. rofi drew a flat panel on
// the bare desktop because that is all a rofi theme can do -- no scrim, no
// entrance, no motion between rows. The three things below are what make this
// read as a surface that arrived rather than a box that blinked into existence,
// and they are the difference the eye actually notices:
//
//   a scrim          separates the panel from whatever is behind it
//   an entrance      scale and fade, so it appears from somewhere
//   a moving highlight  the selection slides between rows instead of teleporting
//
// The geometry still follows the launcher axis, so spotlight / grid / squared
// keep meaning what they meant.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    // Each entry: { glyph?, icon?, label, sublabel?, action? }
    property var items: []
    property string placeholder: "Search"
    property string title: ""
    property bool open: false
    property string layout: Profiles.launcher

    signal accepted(var item)
    signal submitted(string text)
    signal dismissed

    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: open

    property string query: ""
    property int selected: 0

    readonly property var filtered: Fuzzy.rank(items, query)
    readonly property int rowHeight: 46
    readonly property int visibleRows: 8
    readonly property int boxWidth: layout === "grid" ? 720 : 620

    onOpenChanged: {
        if (open) {
            query = "";
            input.text = "";
            selected = 0;
            input.forceActiveFocus();
        }
    }

    function commit() {
        const item = filtered[selected];
        if (!item) {
            // Nothing matched: the typed text IS the input. This is
            // `rofi -show run`, the one mode where an empty list is not a dead
            // end.
            if (root.query)
                root.submitted(root.query);
            return;
        }
        root.accepted(item);
        if (item.action)
            item.action();
    }

    function dismiss() {
        root.dismissed();
    }

    function move(delta) {
        const n = root.filtered.length;
        if (n === 0)
            return;
        root.selected = (root.selected + delta + n) % n;
        list.positionViewAtIndex(root.selected, ListView.Contain);
    }

    // The scrim rofi never had. Without it the panel sits on the desktop with
    // nothing separating the two, which is most of why the first pass read as
    // flatter than the thing it replaced.
    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: root.open ? 0.45 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 130
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.dismiss()
        }
    }

    Item {
        id: boxWrapper

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.layout === "squared" ? (parent.height - height) / 2 : parent.height * 0.16
        width: box.width
        height: box.height

        // Arrives from slightly above and slightly small. 130ms is short enough
        // that it never delays the first keystroke.
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.96
        transform: Translate {
            y: root.open ? 0 : -12

            Behavior on y {
                NumberAnimation {
                    duration: 130
                    easing.type: Easing.OutCubic
                }
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 130
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: 130
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            id: box

            width: root.boxWidth
            height: header.height + divider.height + list.height + footer.height + 20
            radius: root.layout === "squared" ? 10 : 18

            // BG0, not the module backdrop. The panel is its own surface and
            // wants to be darker than the capsules on the bar, exactly as
            // rofi's bg0 was.
            color: Theme.background
            border.width: 1
            border.color: Theme.surfaceContainerHigh

            // Swallow clicks so they never reach the dismiss handler behind.
            MouseArea {
                anchors.fill: parent
            }

            // --- search field --------------------------------------------
            Item {
                id: header

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 62

                Text {
                    id: searchGlyph

                    anchors.left: parent.left
                    anchors.leftMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u{F0349}"
                    font.family: Fonts.symbols
                    font.pointSize: Fonts.size + 4
                    color: Theme.outlineVariant
                }

                TextInput {
                    id: input

                    anchors.left: searchGlyph.right
                    anchors.leftMargin: 14
                    anchors.right: countChip.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height

                    color: Theme.onSurface
                    font.family: Fonts.ui
                    font.pointSize: Fonts.size + 5
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true

                    onTextChanged: {
                        root.query = text;
                        root.selected = 0;
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: root.placeholder
                        color: Theme.outlineVariant
                        font: input.font
                    }

                    Keys.onEscapePressed: root.dismiss()
                    Keys.onReturnPressed: root.commit()
                    Keys.onEnterPressed: root.commit()
                    Keys.onDownPressed: root.move(1)
                    Keys.onUpPressed: root.move(-1)
                    Keys.onTabPressed: root.move(1)
                    Keys.onBacktabPressed: root.move(-1)
                }

                // Result count, which rofi showed nowhere and is genuinely
                // useful while typing.
                Rectangle {
                    id: countChip

                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: countText.implicitWidth + 18
                    height: 24
                    radius: 12
                    color: Theme.surfaceContainer
                    visible: root.filtered.length > 0

                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: root.filtered.length
                        color: Theme.onSurfaceVariant
                        font.family: Fonts.ui
                        font.pointSize: Fonts.sizeSmall
                    }
                }
            }

            Rectangle {
                id: divider

                anchors.top: header.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                height: 1
                color: Theme.surfaceContainerHigh
            }

            // --- results ---------------------------------------------------
            ListView {
                id: list

                anchors.top: divider.bottom
                anchors.topMargin: 8
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 10
                anchors.rightMargin: 10

                height: Math.min(root.visibleRows, Math.max(1, root.filtered.length)) * root.rowHeight
                clip: true
                model: root.filtered
                currentIndex: root.selected
                boundsBehavior: Flickable.StopAtBounds

                // The selection slides between rows instead of one rectangle
                // switching colour and another switching back.
                highlightFollowsCurrentItem: true
                highlightMoveDuration: 130
                highlightResizeDuration: 0

                highlight: Rectangle {
                    radius: 10
                    color: Theme.primary
                    opacity: 0.16
                    border.width: 1
                    border.color: Theme.primary
                }

                delegate: Item {
                    id: row

                    required property var modelData
                    required property int index
                    readonly property bool current: index === root.selected

                    width: list.width
                    height: root.rowHeight

                    // The keybind, right-aligned, where the row is empty
                    // anyway. The menu is the only place these are ever seen,
                    // so it is also the only chance to learn them.
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        visible: row.modelData.hint !== undefined && row.modelData.hint !== ""

                        Repeater {
                            model: row.modelData.hint ? String(row.modelData.hint).split("+") : []

                            Rectangle {
                                required property string modelData

                                anchors.verticalCenter: parent.verticalCenter
                                implicitWidth: cap.implicitWidth + 12
                                implicitHeight: 20
                                radius: 5
                                color: row.current ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                                border.width: 1
                                border.color: Theme.surfaceContainerHighest

                                Text {
                                    id: cap
                                    anchors.centerIn: parent
                                    text: modelData.trim()
                                    color: row.current ? Theme.onSurfaceVariant : Theme.outlineVariant
                                    font.family: Fonts.mono
                                    font.pointSize: Fonts.sizeSmall - 2
                                    font.weight: 600
                                }
                            }
                        }
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 130
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 14

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 26
                            visible: source.toString() !== ""
                            source: row.modelData.icon || ""
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: text !== ""
                            text: row.modelData.glyph || ""
                            font.family: Fonts.symbols
                            font.pointSize: Fonts.size + 4
                            color: row.current ? Theme.primary : Theme.onSurfaceVariant
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: row.modelData.label
                                color: row.current ? Theme.onSurface : Theme.secondaryFixedDim
                                font.family: Fonts.ui
                                font.pointSize: Fonts.size + 1
                                font.weight: row.current ? 600 : 400
                            }

                            Text {
                                visible: text !== ""
                                text: row.modelData.sublabel || ""
                                color: Theme.outlineVariant
                                font.family: Fonts.ui
                                font.pointSize: Fonts.sizeSmall - 1
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.selected = row.index
                        onClicked: {
                            root.selected = row.index;
                            root.commit();
                        }
                    }
                }
            }

            // --- empty state -------------------------------------------------
            Text {
                anchors.centerIn: list
                visible: root.filtered.length === 0
                text: root.query ? "No match  —  press enter to run it" : "Nothing here"
                color: Theme.outlineVariant
                font.family: Fonts.ui
                font.pointSize: Fonts.sizeSmall
            }

            // --- key hints ----------------------------------------------------
            Item {
                id: footer

                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 30

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.title
                    color: Theme.outlineVariant
                    font.family: Fonts.ui
                    font.pointSize: Fonts.sizeSmall - 1
                    font.weight: 600
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: "↑↓ move    ↵ select    esc close"
                    color: Theme.outlineVariant
                    font.family: Fonts.ui
                    font.pointSize: Fonts.sizeSmall - 1
                }
            }
        }
    }
}
