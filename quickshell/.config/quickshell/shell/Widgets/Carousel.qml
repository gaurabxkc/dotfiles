import QtQuick
import "root:/Config"

// Coverflow. The centre card is the selection, shown large; neighbours fall
// away in scale and opacity on both sides.
//
// This is the engine carousel.py already provides for theme-pick, wall-pick and
// bar-pick, and it is the reason those pickers feel like choosing and a list
// feels like reading. Like that module, it owns geometry, easing and input only
// -- what a card IS comes from the caller's delegate, so the same component
// shows a wallpaper, a palette mockup or a bar mockup without knowing which.
FocusScope {
    id: root

    property alias model: view.model
    property alias currentIndex: view.currentIndex
    property Component card
    property int cardWidth: 460
    property int cardHeight: 280
    property int visibleCards: 5

    signal accepted(int index)
    signal cancelled

    implicitHeight: cardHeight + 20

    PathView {
        id: view

        anchors.fill: parent
        focus: true

        pathItemCount: root.visibleCards
        cacheItemCount: 4
        highlightRangeMode: PathView.StrictlyEnforceRange
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        movementDirection: PathView.Shortest

        // Slower than the default flick so the slide reads as one card moving
        // into place rather than a scroll.
        highlightMoveDuration: 260
        flickDeceleration: 2200

        path: Path {
            startX: -root.cardWidth * 0.35
            startY: view.height / 2

            PathAttribute {
                name: "cardScale"
                value: 0.62
            }
            PathAttribute {
                name: "cardOpacity"
                value: 0.30
            }
            PathAttribute {
                name: "cardZ"
                value: 0
            }

            PathLine {
                x: view.width / 2
                y: view.height / 2
            }

            PathAttribute {
                name: "cardScale"
                value: 1.0
            }
            PathAttribute {
                name: "cardOpacity"
                value: 1.0
            }
            PathAttribute {
                name: "cardZ"
                value: 10
            }

            PathLine {
                x: view.width + root.cardWidth * 0.35
                y: view.height / 2
            }

            PathAttribute {
                name: "cardScale"
                value: 0.62
            }
            PathAttribute {
                name: "cardOpacity"
                value: 0.30
            }
            PathAttribute {
                name: "cardZ"
                value: 0
            }
        }

        delegate: Item {
            id: slot

            required property int index
            required property var modelData

            readonly property bool current: PathView.isCurrentItem

            width: root.cardWidth
            height: root.cardHeight
            z: PathView.cardZ === undefined ? 0 : PathView.cardZ
            scale: PathView.cardScale === undefined ? 1 : PathView.cardScale
            opacity: PathView.cardOpacity === undefined ? 1 : PathView.cardOpacity

            Behavior on scale {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            // The selection ring, in the accent -- the one piece of chrome the
            // card delegate does not have to draw itself.
            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                radius: 22
                color: "transparent"
                border.width: 3
                border.color: Theme.primary
                opacity: slot.current ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                    }
                }
            }

            Loader {
                id: cardLoader

                anchors.fill: parent
                sourceComponent: root.card

                // Assigned after creation rather than declared required on the
                // card: a Loader constructs the object itself, so a required
                // property has nothing to satisfy it and the card comes up
                // blank. `current` is bound, not copied, because it changes as
                // the carousel moves.
                onLoaded: {
                    item.modelData = slot.modelData;
                    item.current = Qt.binding(() => slot.current);
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (slot.current)
                        root.accepted(slot.index);
                    else
                        view.currentIndex = slot.index;
                }
            }
        }

        Keys.onLeftPressed: view.decrementCurrentIndex()
        Keys.onRightPressed: view.incrementCurrentIndex()
        Keys.onReturnPressed: root.accepted(view.currentIndex)
        Keys.onEnterPressed: root.accepted(view.currentIndex)
        Keys.onEscapePressed: root.cancelled()

        // Scrolling the wheel walks the carousel, which is what the pointer
        // expects when the cards are this large.
        WheelHandler {
            onWheel: event => {
                if (event.angleDelta.y > 0)
                    view.decrementCurrentIndex();
                else
                    view.incrementCurrentIndex();
            }
        }
    }
}
