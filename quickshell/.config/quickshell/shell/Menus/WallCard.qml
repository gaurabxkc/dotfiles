import QtQuick
import Quickshell.Widgets
import "root:/Config"

// A wallpaper, shown as the wallpaper.
//
// The whole reason wall-pick exists as a GTK carousel rather than a rofi list
// is that a filename tells you nothing about an image. Qt does the downscaling
// in the image loader via sourceSize, so unlike carousel.py this needs no SHA
// thumbnail cache on disk -- and no LD_PRELOAD dance to get a layer surface.
ClippingRectangle {
    id: root

    // Not `required`: these are filled in by the Carousel's Loader after
    // creation, and a required property cannot be satisfied that way.
    property var modelData: ({})
    property bool current: false

    readonly property string path: modelData && modelData.path ? modelData.path : ""
    readonly property bool isActive: modelData ? modelData.active === true : false

    radius: 20
    color: Theme.surfaceContainerHigh

    Image {
        id: image

        anchors.fill: parent
        source: "file://" + root.path
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true

        // Decode at roughly the size drawn rather than full resolution. A
        // folder of 4K wallpapers will exhaust memory without this.
        sourceSize.width: 640
        sourceSize.height: 400

        opacity: status === Image.Ready ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 220
            }
        }
    }

    // Something to look at while a large image decodes, so the carousel does
    // not flash empty as it moves.
    Text {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready
        text: image.status === Image.Error ? "unreadable" : "loading"
        color: Theme.outlineVariant
        font.family: Fonts.ui
        font.pointSize: Fonts.sizeSmall
    }

    // A scrim under the filename. Wallpapers are arbitrary images and light
    // ones would otherwise swallow the label whole.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 46

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "#00000000"
            }
            GradientStop {
                position: 1.0
                color: "#cc000000"
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 12
        text: root.modelData && root.modelData.label ? root.modelData.label : ""
        color: "#ffffff"
        font.family: Fonts.ui
        font.pointSize: Fonts.sizeSmall
        font.weight: 600
        elide: Text.ElideMiddle
    }

    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 10
        width: activeLabel.implicitWidth + 14
        height: 20
        radius: 10
        color: Theme.primary
        visible: root.isActive

        Text {
            id: activeLabel
            anchors.centerIn: parent
            text: "current"
            color: Theme.onPrimary
            font.family: Fonts.ui
            font.pointSize: Fonts.sizeSmall - 2
            font.weight: 600
        }
    }
}
