import QtQuick
import Quickshell.Widgets
import "root:/Config"
import "root:/Services"

// A palette, drawn in its own colours.
//
// theme-pick renders a mockup rather than a swatch strip, and that is the right
// call: what you actually want to know is how the desktop will look, which is a
// question about how the colours sit TOGETHER -- a bar over a background, body
// text on a surface, an accent doing the highlighting. A list of names answers
// none of that, and a row of squares only half of it.
//
// Everything here reads from Palettes, never from Theme, so each card is drawn
// in the palette it represents rather than the one currently active.
ClippingRectangle {
    id: root

    // Not `required`: these are filled in by the Carousel's Loader after
    // creation, and a required property cannot be satisfied that way.
    property var modelData: ({})
    property bool current: false

    readonly property string slug: modelData && modelData.slug ? modelData.slug : ""
    readonly property bool isActive: modelData ? modelData.active === true : false

    function c(key) {
        return root.slug ? Palettes.get(root.slug, key) : Theme.surfaceContainer;
    }

    radius: 20
    color: c("BG0")

    Column {
        anchors.fill: parent
        spacing: 0

        // --- the mock bar -------------------------------------------------
        Rectangle {
            width: parent.width
            height: 30
            color: root.c("BG1")

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Repeater {
                    model: 3

                    Rectangle {
                        width: 22
                        height: 12
                        radius: 6
                        color: root.c("BG2")
                    }
                }
            }

            // The active-workspace pill, which is where the accent does most of
            // its work on this desktop.
            Rectangle {
                anchors.centerIn: parent
                width: 34
                height: 14
                radius: 7
                color: root.c("ACCENT")
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Rectangle {
                    width: 26
                    height: 12
                    radius: 6
                    color: root.c("BG2")
                }

                Rectangle {
                    width: 16
                    height: 12
                    radius: 6
                    color: root.c("BG2")
                }
            }
        }

        // --- the mock window ----------------------------------------------
        Item {
            width: parent.width
            height: parent.height - 30

            Rectangle {
                anchors.fill: parent
                anchors.margins: 18
                anchors.bottomMargin: 42
                radius: 12
                color: root.c("BG1")
                border.width: 1
                border.color: root.c("BORDER_ACTIVE")

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 12
                    spacing: 7

                    Rectangle {
                        width: 70
                        height: 8
                        radius: 4
                        color: root.c("ACCENT2")
                    }

                    Rectangle {
                        width: parent.width * 0.85
                        height: 6
                        radius: 3
                        color: root.c("FG1")
                    }

                    Rectangle {
                        width: parent.width * 0.6
                        height: 6
                        radius: 3
                        color: root.c("FG2")
                    }

                    Rectangle {
                        width: parent.width * 0.7
                        height: 6
                        radius: 3
                        color: root.c("FG3")
                    }
                }
            }

            // --- the hues, which the mockup alone does not show ------------
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                spacing: 7

                Repeater {
                    model: ["RED", "ORANGE", "YELLOW", "GREEN", "CYAN", "BLUE", "MAGENTA"]

                    Rectangle {
                        required property string modelData
                        width: 16
                        height: 16
                        radius: 8
                        color: root.c(modelData)
                    }
                }
            }
        }
    }

    // Marks the palette that is already applied, so the carousel says where you
    // are as well as where you could go.
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 10
        width: activeLabel.implicitWidth + 14
        height: 20
        radius: 10
        color: root.c("ACCENT")
        visible: root.isActive

        Text {
            id: activeLabel
            anchors.centerIn: parent
            text: "active"
            color: root.c("BG0")
            font.family: Fonts.ui
            font.pointSize: Fonts.sizeSmall - 2
            font.weight: 600
        }
    }
}
