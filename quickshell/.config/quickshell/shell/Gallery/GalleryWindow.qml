import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The theme and wallpaper carousels, in the shell's Style.
//
// The same layout as the GTK pickers it replaces -- 16:9 cards in a row with
// the chosen one large in the middle and its neighbours tucked behind -- over
// a soft scrim, with Style's corners and outline, the accent ring on the
// centre card, a "current" mark, and a palette strip under each theme.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:gallery"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Gallery.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    property real shown: Gallery.open ? 1 : 0
    Behavior on shown {
        NumberAnimation {
            duration: Style.mid
            easing.type: Easing.OutCubic
        }
    }
    visible: Gallery.open || shown > 0.01

    readonly property real cardW: 340
    readonly property real cardH: 191
    readonly property real spacingX: 330

    // A scrim, so the cards read as the one thing on screen.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.72 * root.shown)
    }

    TapHandler {
        onTapped: Gallery.open = false
    }

    Item {
        anchors.fill: parent
        focus: Gallery.open
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Left:
            case Qt.Key_H:
            case Qt.Key_Up:
            case Qt.Key_K:
                Gallery.move(-1);
                break;
            case Qt.Key_Right:
            case Qt.Key_L:
            case Qt.Key_Down:
            case Qt.Key_J:
                Gallery.move(1);
                break;
            case Qt.Key_Tab:
                Gallery.tab(1);
                break;
            case Qt.Key_Backtab:
                Gallery.tab(-1);
                break;
            case Qt.Key_1:
            case Qt.Key_2:
            case Qt.Key_3:
            case Qt.Key_4:
                Gallery.load(Gallery.modes[event.key - Qt.Key_1]);
                break;
            case Qt.Key_Home:
                Gallery.index = 0;
                break;
            case Qt.Key_End:
                Gallery.index = Gallery.items.length - 1;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                Gallery.apply();
                break;
            case Qt.Key_Escape:
                Gallery.open = false;
                break;
            default:
                return;
            }
            event.accepted = true;
        }
    }

    WheelHandler {
        onWheel: e => Gallery.move(e.angleDelta.y > 0 || e.angleDelta.x > 0 ? -1 : 1)
    }

    // The tabs: Theme, Wallpaper, Prompt, Panel. Tab / Shift+Tab or 1-4.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 - root.cardH / 2 - 84
        width: tabs.implicitWidth + 8
        height: 36
        radius: Style.rMedium
        color: Style.s0
        border.width: Style.outlineWidth
        border.color: Style.outline
        opacity: root.shown

        TapHandler {}

        Row {
            id: tabs
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                model: Gallery.modes

                Rectangle {
                    id: tabItem
                    required property string modelData
                    required property int index
                    readonly property bool sel: Gallery.mode === modelData
                    width: tabLabel.implicitWidth + 28
                    height: 28
                    radius: Style.rSmall
                    color: sel ? Style.selectFill : tabHover.hovered ? Style.s1 : "transparent"

                    Rectangle {
                        visible: tabItem.sel
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        width: 14
                        height: Style.selectBarWidth
                        radius: height / 2
                        color: Style.selectBar
                    }

                    Txt {
                        id: tabLabel
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -1
                        text: Gallery.titles[tabItem.modelData]
                        px: Style.body
                        weight: tabItem.sel ? Style.strong : Style.regular
                        color: tabItem.sel ? Style.ink : Style.inkSoft
                    }

                    HoverHandler {
                        id: tabHover
                    }

                    TapHandler {
                        onTapped: Gallery.load(tabItem.modelData)
                    }
                }
            }
        }
    }

    Txt {
        visible: Gallery.loading && Gallery.items.length === 0
        anchors.centerIn: parent
        text: "Making thumbnails…"
        px: Style.body
        color: Style.inkSoft
    }

    Item {
        id: stage
        anchors.fill: parent
        opacity: root.shown

        Repeater {
            model: Gallery.items

            Item {
                id: slot

                required property var modelData
                required property int index

                // Signed distance from the centre the short way round the
                // circle, so the first item sits just right of the last.
                readonly property int n: Gallery.items.length
                readonly property int d: {
                    let k = ((index - Gallery.index) % n + n) % n;
                    return k > n / 2 ? k - n : k;
                }
                readonly property int ad: Math.abs(d)
                readonly property bool centre: d === 0
                readonly property real s: centre ? 1.0 : ad === 1 ? 0.8 : 0.66

                // Two neighbours a side. A card wrapping from one end to the
                // other does it from out here, hidden, not across the screen.
                visible: ad <= 2
                z: 10 - ad
                width: root.cardW
                height: root.cardH + 80
                x: root.width / 2 + d * root.spacingX - (ad > 1 ? Math.sign(d) * (ad - 1) * 50 : 0) - width / 2
                y: root.height / 2 - root.cardH / 2
                scale: s
                opacity: ad <= 2 ? 1 : 0.6

                Behavior on x {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: 260
                    }
                }

                RectangularShadow {
                    anchors.fill: card
                    radius: card.radius
                    offset.y: 6
                    blur: 24
                    color: Style.shadow
                }

                ClippingRectangle {
                    id: card
                    width: root.cardW
                    height: root.cardH
                    radius: Style.rMedium
                    color: slot.modelData.palette.length ? slot.modelData.palette[0] : Style.s1

                    Image {
                        visible: Gallery.mode === "theme" || Gallery.mode === "wall"
                        anchors.fill: parent
                        source: visible && slot.modelData.thumb ? "file://" + slot.modelData.thumb : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        mipmap: true
                    }

                    // A prompt: starship's real output, in a terminal.
                    Rectangle {
                        visible: Gallery.mode === "prompt"
                        anchors.fill: parent
                        color: Theme.surface

                        Column {
                            x: 14
                            y: 16
                            width: parent.width - 28
                            spacing: 3

                            Repeater {
                                model: Gallery.mode === "prompt" ? (slot.modelData.lines || []) : []

                                Item {
                                    id: promptLine
                                    required property var modelData
                                    required property int index
                                    width: parent.width
                                    height: 16

                                    Row {
                                        Repeater {
                                            model: promptLine.modelData
                                            Rectangle {
                                                required property var modelData
                                                width: run.implicitWidth
                                                height: 16
                                                color: modelData[2] || "transparent"
                                                Text {
                                                    id: run
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: parent.modelData[0]
                                                    color: parent.modelData[1] || Theme.onSurface
                                                    font.family: Style.mono
                                                    font.pixelSize: 12
                                                    font.bold: parent.modelData[3]
                                                    renderType: Text.QtRendering
                                                }
                                            }
                                        }
                                    }

                                    // The right-hand prompt, on the last line.
                                    Row {
                                        visible: promptLine.index === (slot.modelData.lines || []).length - 1
                                        anchors.right: parent.right
                                        Repeater {
                                            model: parent.visible ? (slot.modelData.right || []) : []
                                            Rectangle {
                                                required property var modelData
                                                width: rrun.implicitWidth
                                                height: 16
                                                color: modelData[2] || "transparent"
                                                Text {
                                                    id: rrun
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: parent.modelData[0]
                                                    color: parent.modelData[1] || Theme.onSurface
                                                    font.family: Style.mono
                                                    font.pixelSize: 12
                                                    font.bold: parent.modelData[3]
                                                    renderType: Text.QtRendering
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // What was typed after it.
                            Text {
                                text: "ls"
                                color: Theme.onSurface
                                font.family: Style.mono
                                font.pixelSize: 12
                                renderType: Text.QtRendering
                                topPadding: 2
                            }
                        }
                    }

                    // A panel profile: the control centre in miniature, on
                    // the right of a desktop, with the widgets it carries.
                    Rectangle {
                        visible: Gallery.mode === "panel"
                        anchors.fill: parent
                        color: Theme.surface

                        Image {
                            anchors.fill: parent
                            source: parent.visible && Theme.wallpaper ? "file://" + Theme.wallpaper : ""
                            sourceSize: Qt.size(340, 191)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            opacity: 0.45
                        }

                        Rectangle {
                            id: mini
                            readonly property real k: 0.36
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            y: 8
                            width: ({ minimal: 300, essentials: 340, full: 360 }[slot.modelData.key] || 360) * k * 1.05
                            height: parent.height - 16
                            radius: Style.rMedium * 0.8
                            color: Style.s0
                            border.width: 1
                            border.color: Style.outline

                            Column {
                                x: 5
                                y: 6
                                width: parent.width - 10
                                spacing: 3

                                Repeater {
                                    model: Gallery.mode === "panel" ? (slot.modelData.widgets || []) : []

                                    Item {
                                        id: w
                                        required property string modelData
                                        readonly property string kind: modelData.split("#")[0]
                                        width: parent.width
                                        height: kind === "title" ? 10 : kind === "dnd" ? 9 : kind === "buttons-grid" ? 16 : kind === "mpris" ? 30 : kind === "notifications" ? 44 : 9

                                        Rectangle {
                                            visible: w.kind !== "buttons-grid" && w.kind !== "notifications"
                                            anchors.fill: parent
                                            radius: 3
                                            color: Style.s1
                                            Rectangle {
                                                visible: w.kind === "volume" || w.kind === "backlight"
                                                x: 6
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: (parent.width - 12) * 0.6
                                                height: 2
                                                radius: 1
                                                color: Style.accent
                                            }
                                            Rectangle {
                                                visible: w.kind === "mpris"
                                                x: 5
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 20
                                                height: 20
                                                radius: 3
                                                color: Style.s3
                                            }
                                        }

                                        Row {
                                            visible: w.kind === "buttons-grid"
                                            anchors.fill: parent
                                            spacing: 3
                                            Repeater {
                                                model: 4
                                                Rectangle {
                                                    required property int index
                                                    width: (w.width - 9) / 4
                                                    height: w.height
                                                    radius: 3
                                                    color: index === 0 && w.modelData.indexOf("toggles") !== -1 ? Style.onFill : Style.s1
                                                }
                                            }
                                        }

                                        Column {
                                            visible: w.kind === "notifications"
                                            anchors.fill: parent
                                            spacing: 3
                                            Repeater {
                                                model: 3
                                                Rectangle {
                                                    width: w.width
                                                    height: 12
                                                    radius: 3
                                                    color: Style.s1
                                                    border.width: 1
                                                    border.color: Style.outline
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Neighbours are solid but dimmed, so nothing behind shows
                // through them.
                Rectangle {
                    anchors.fill: card
                    radius: card.radius
                    color: "black"
                    opacity: slot.centre ? 0 : slot.ad === 1 ? 0.45 : 0.65
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 260
                        }
                    }
                }

                // The ring: accent on the centre card, a hairline elsewhere.
                Rectangle {
                    anchors.fill: card
                    anchors.margins: slot.centre ? -3 : 0
                    radius: card.radius + (slot.centre ? 3 : 0)
                    color: "transparent"
                    border.width: slot.centre ? 2 : Style.outlineWidth
                    border.color: slot.centre ? Style.accent : Style.outline
                }

                // "Current" mark on whatever is applied now.
                Rectangle {
                    visible: slot.modelData.current
                    // Bottom right: the one corner no card type draws into.
                    x: root.cardW - width - 10
                    y: root.cardH - height - 10
                    width: cur.implicitWidth + 16
                    height: 22
                    radius: Style.rSmall
                    color: Style.s0
                    border.width: Style.outlineWidth
                    border.color: Style.outline
                    Txt {
                        id: cur
                        anchors.centerIn: parent
                        text: "Current"
                        px: Style.small
                        color: Style.ink
                    }
                }

                Column {
                    visible: slot.centre
                    anchors.horizontalCenter: card.horizontalCenter
                    y: card.height + 14
                    spacing: 8

                    Txt {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: slot.modelData.name
                        px: Style.title
                        weight: Style.strong
                        color: "white"
                    }

                    // The palette, for a theme: background, text, accent and
                    // the four state colours.
                    Row {
                        visible: slot.modelData.palette.length > 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 6
                        Repeater {
                            model: [1, 2, 3, 4, 5, 6, 7]
                            Rectangle {
                                required property int modelData
                                width: 14
                                height: 14
                                radius: 7
                                color: slot.modelData.palette[modelData] || "transparent"
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.25)
                            }
                        }
                    }
                }

                TapHandler {
                    onTapped: {
                        if (slot.centre)
                            Gallery.apply();
                        else
                            Gallery.index = slot.index;
                    }
                }
            }
        }
    }

    // Position, under the cards.
    Txt {
        visible: Gallery.items.length > 1
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 + root.cardH / 2 + 96
        text: (Gallery.index + 1) + " / " + Gallery.items.length
        px: Style.small
        color: Qt.rgba(1, 1, 1, 0.6)
        opacity: root.shown
    }
}
