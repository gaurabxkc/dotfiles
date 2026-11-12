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
            case Qt.Key_Tab:
                Gallery.move(1);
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

    // Title: which carousel this is.
    Txt {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 - root.cardH / 2 - 56
        text: Gallery.mode === "theme" ? "Theme" : "Wallpaper"
        px: Style.title
        weight: Style.strong
        color: Style.ink
        opacity: root.shown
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
                        anchors.fill: parent
                        source: slot.modelData.thumb ? "file://" + slot.modelData.thumb : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        mipmap: true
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
                    x: 10
                    y: 10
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
