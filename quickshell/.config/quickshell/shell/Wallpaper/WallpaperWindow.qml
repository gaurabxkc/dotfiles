import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"

// The wallpaper, drawn by the shell on the background layer -- what
// awww-daemon did.
//
// Follows WALLPAPER in the theme state file, which theme-set and wall-set
// write, and takes `qs -c shell ipc call wallpaper set <path>` for an
// immediate change. A new image fades in over the old one.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.surface

    // Set by IPC ahead of the state file; the state file wins once it says
    // the same thing, or anything newer.
    property string override: ""
    readonly property string path: override !== "" ? override : Theme.wallpaper

    Connections {
        target: Theme
        function onWallpaperChanged() {
            root.override = "";
        }
    }

    // Two layers: the one on screen, and the next one fading in over it.
    property bool flip: false

    onPathChanged: {
        if (!path)
            return;
        const next = flip ? a : b;
        next.source = "file://" + path;
    }

    component Layer: Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width * (root.screen ? root.screen.devicePixelRatio : 1), root.height * (root.screen ? root.screen.devicePixelRatio : 1))
        asynchronous: true
        cache: false
        smooth: true
        opacity: 0

        Behavior on opacity {
            NumberAnimation {
                duration: 700
                easing.type: Easing.InOutQuad
            }
        }
    }

    Layer {
        id: a
        z: root.flip ? 0 : 1
        onStatusChanged: if (status === Image.Ready && source == ("file://" + root.path)) {
            opacity = 1;
            root.flip = false;
            b.opacity = 0;
            release.target = b;
            release.restart();
        }
    }

    Layer {
        id: b
        z: root.flip ? 1 : 0
        onStatusChanged: if (status === Image.Ready && source == ("file://" + root.path)) {
            opacity = 1;
            root.flip = true;
            a.opacity = 0;
            release.target = a;
            release.restart();
        }
    }

    // Once the fade is over, the faded-out layer lets go of its image: a
    // full-screen picture is ~9 MB decoded, plus its texture, and it would
    // otherwise sit there invisible until the next change.
    Timer {
        id: release
        property var target: null
        interval: 900
        onTriggered: if (target && target.opacity === 0)
            target.source = ""
    }
}
