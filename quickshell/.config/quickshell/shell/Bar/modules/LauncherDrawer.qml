import QtQuick
import Quickshell.Io
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// The distro glyph, opening onto eight app buttons.
//
// Same eight commands the custom/ modules ran, carried over verbatim including
// the two that were deliberately rewritten: nvim is wrapped in a terminal
// because launching a TUI bare gives a process with no terminal attached, and
// Office routes to the web app to agree with mimeapps.list.
//
// The per-app colours are literal hex in the stylesheet, not theme roles -- they
// are brand colours, and they stayed put across all eight palettes. Reproduced
// as literals for the same reason: Spotify green is Spotify green on Nord too.
// Only the distro glyph is themed, and it is @primary.
Drawer {
    id: root

    property var apps: Icons.apps

    // #custom-distro: padding 6px 15px 6px 10px
    handleLeftMargin: 10
    handleRightMargin: 15

    readonly property var appColors: ["#a6e3a1"     // terminal
        , "#89b4fa"                                 // code
        , "#cba6f7"                                 // obsidian
        , "#ff6f4c"                                 // office
        , "#f9e2af"                                 // files
        , "#1db954"                                 // spotify
        , "#fab387"                                 // browser
    ]

    handle: Icon {
        text: root.apps[0].icon
        color: Theme.primary
    }

    content: Row {
        spacing: 0

        Repeater {
            model: root.apps.slice(1)

            // padding: 0px 10px on each button.
            Item {
                required property var modelData
                required property int index

                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: glyph.implicitWidth + 20
                implicitHeight: glyph.implicitHeight

                Icon {
                    id: glyph
                    anchors.centerIn: parent
                    text: modelData.icon
                    color: root.appColors[index] || Theme.secondaryFixedDim
                    opacity: hover.hovered ? 1.0 : 0.85
                    scale: hover.hovered ? 1.12 : 1.0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 120
                        }
                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: 120
                        }
                    }
                }

                HoverHandler {
                    id: hover
                }

                TapHandler {
                    onTapped: launcher.exec(modelData.exec)
                }
            }
        }
    }

    Process {
        id: proc
    }

    QtObject {
        id: launcher

        function exec(cmd) {
            if (!cmd)
                return;
            proc.running = false;
            proc.command = ["sh", "-c", cmd];
            proc.running = true;
        }
    }
}
