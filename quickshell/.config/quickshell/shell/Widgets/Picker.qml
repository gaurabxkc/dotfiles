import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "root:/Config"
import "../lib/Fuzzy.js" as Fuzzy

// The one list UI.
//
// rofi was the universal picker here: launcher, run dialog, clipboard, power
// menu, seven desk-* menus and six theme pickers, all of it dmenu piped through
// a shell script. This is the component all of those become, which is why it
// carries the layout axis (spotlight / grid / squared) itself rather than each
// caller reimplementing it -- the three .rasi templates collapse into three
// property sets here.
//
// Nesting comes free by pushing a new item list onto the stack, which is what
// desk/bin/lib/menu.sh was hand-rolling with recursive shell calls.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    // Each entry: { glyph?, icon?, label, sublabel?, action? }
    property var items: []
    property string placeholder: "Search"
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
    readonly property int boxWidth: layout === "grid" ? 720 : 560

    onOpenChanged: {
        if (open) {
            query = "";
            selected = 0;
            input.forceActiveFocus();
        }
    }

    // Neither of these touches `open`. The controller owns that, so binding
    // open to it here is not broken the first time something is picked.
    function commit() {
        const item = filtered[selected];
        if (!item) {
            // Nothing matched: the typed text IS the input. This is `rofi -show
            // run`, and it is the only mode where an empty list is not a
            // dead end.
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

    // Click anywhere outside the box closes it. On a layer surface holding
    // exclusive keyboard focus this is the only dismissal a pointer has --
    // there is no window frame to click away from.
    MouseArea {
        anchors.fill: parent
        onClicked: root.dismiss()
    }

    Rectangle {
        id: box

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.layout === "squared" ? (parent.height - height) / 2 : parent.height * 0.18
        width: root.boxWidth
        height: Math.min(parent.height * 0.7, 74 + list.contentHeight)
        radius: root.layout === "squared" ? 8 : 20
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.surfaceContainerHighest

        // Swallow clicks so they never reach the dismiss handler behind.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            Item {
                id: header
                width: parent.width
                height: 30

                TextInput {
                    id: input

                    anchors.fill: parent
                    color: Theme.onSurface
                    font.family: Fonts.ui
                    font.pointSize: Fonts.size + 4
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
                    Keys.onDownPressed: root.selected = Math.min(root.selected + 1, root.filtered.length - 1)
                    Keys.onUpPressed: root.selected = Math.max(root.selected - 1, 0)
                    Keys.onTabPressed: root.selected = (root.selected + 1) % Math.max(1, root.filtered.length)
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.surfaceContainerHighest
            }

            ListView {
                id: list

                width: parent.width
                height: parent.height - header.height - 24
                clip: true
                model: root.filtered
                currentIndex: root.selected
                highlightMoveDuration: 90
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: row

                    required property var modelData
                    required property int index
                    readonly property bool current: index === root.selected

                    width: list.width
                    height: 42
                    radius: 12
                    color: current ? Theme.primary : "transparent"

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 24
                            visible: source.toString() !== ""
                            source: row.modelData.icon || ""
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: text !== ""
                            text: row.modelData.glyph || ""
                            font.family: Fonts.symbols
                            font.pointSize: Fonts.size + 3
                            color: row.current ? Theme.onPrimary : Theme.onSurface
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                text: row.modelData.label
                                color: row.current ? Theme.onPrimary : Theme.onSurface
                                font.family: Fonts.ui
                                font.pointSize: Fonts.size
                            }

                            Text {
                                visible: text !== ""
                                text: row.modelData.sublabel || ""
                                color: row.current ? Theme.onPrimary : Theme.onSurfaceVariant
                                font.family: Fonts.ui
                                font.pointSize: Fonts.sizeSmall - 1
                                opacity: 0.8
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.selected = row.index;
                            root.commit();
                        }
                    }
                }
            }
        }
    }
}
