import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The toasts: top right, newest on top, under the bar.
//
// Measured off swaync: cards 353.3 wide with their right edge 13.3 from the
// screen edge, the first one 12.7px under the bar, 25px between cards. Each
// slides in from 16px to the right over 180ms, as swaync's slideInRight did.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:notifications"
    WlrLayershell.layer: WlrLayer.Overlay

    anchors {
        top: true
        right: true
    }
    margins.top: 13
    margins.right: 5

    // Tablet mode draws the cards bigger (Widgets/Zoom.qml).
    implicitWidth: Math.ceil((353.3 + 16) * Tablet.zoom)
    implicitHeight: Math.max(1, Math.ceil((stack.implicitHeight + 24) * Tablet.zoom))
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    visible: Notifs.popups.length > 0 && !Panel.open

    // Only the cards take clicks; the gaps between them stay click-through.
    mask: Region {
        item: stack
    }

    Zoom {
        Column {
            id: stack

            x: 8
            y: 0
            spacing: 25

            // ScriptModel keeps a card for as long as its entry stays in the list,
            // so a new toast does not rebuild -- and re-animate -- the others.
            Repeater {
                model: ScriptModel {
                    values: Notifs.popups
                }

                Card {
                    id: card

                    required property var modelData

                    entry: modelData
                    cardWidth: 353.3

                    onCloseRequested: Notifs.dismiss(modelData)
                    onActivated: Notifs.dismiss(modelData)

                    // The toast goes; the notification stays in the panel.
                    Timer {
                        id: life
                        interval: Notifs.timeoutFor(card.modelData.n)
                        running: interval > 0 && !card.hovered
                        onTriggered: Notifs.hidePopup(card.modelData)
                    }

                    Connections {
                        target: card.modelData
                        function onGenerationChanged() {
                            life.restart();
                        }
                    }

                    opacity: 0
                    transform: Translate {
                        id: slide
                        x: 16
                    }
                    Component.onCompleted: enter.start()

                    ParallelAnimation {
                        id: enter
                        NumberAnimation {
                            target: card
                            property: "opacity"
                            to: 1
                            duration: 180
                        }
                        NumberAnimation {
                            target: slide
                            property: "x"
                            to: 0
                            duration: 180
                            easing.type: Easing.InOutQuad
                        }
                    }
                }
            }
        }
    }
}
