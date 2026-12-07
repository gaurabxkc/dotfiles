import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G

// group/tray-group: the notification bell, and the system tray behind it.
Pill {
    id: root

    padL: 0
    padR: 0

    property bool menuOpen: false

    TrayMenu {
        id: menu
        onVisibleChanged: if (!visible)
            root.menuOpen = false
    }

    Reveal {
        open: root.hovered || root.menuOpen
        duration: 500

        // #tray: padding 4px 9px, icons 16px, 10px apart.
        Item {
            height: parent.height
            implicitWidth: icons.implicitWidth + (icons.implicitWidth > 0 ? 18 : 0)

            Row {
                id: icons

                x: 9
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Repeater {
                    // By id, so the order is the same after every restart.
                    // waybar took whichever applet answered first.
                    model: [...SystemTray.items.values].sort((a, b) => a.id < b.id ? -1 : a.id > b.id ? 1 : 0)

                    IconImage {
                        id: entry

                        required property var modelData

                        implicitSize: 16
                        source: modelData.icon

                        HoverHandler {
                            id: hover
                        }

                        Tip {
                            item: entry
                            active: hover.hovered
                            x: root.pointerX
                            y: root.pointerY
                            text: entry.modelData.tooltipTitle || entry.modelData.title || ""
                        }

                        // waybar: left activates, middle is the secondary
                        // action, right opens the menu. An item that is
                        // nothing but a menu opens it on any click.
                        TapHandler {
                            id: trayTap
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            // Touch: holding an icon opens its menu, as a
                            // right click does.
                            longPressThreshold: 0.5
                            onLongPressed: {
                                const item = entry.modelData;
                                if (point.device.type !== PointerDevice.TouchScreen || !item.hasMenu)
                                    return;
                                const p = entry.mapToItem(null, point.position.x, point.position.y);
                                root.menuOpen = true;
                                menu.handle = item.menu;
                                menu.popupAt(entry.QsWindow.window, p.x, p.y);
                            }
                            onTapped: (point, button) => {
                                const item = entry.modelData;
                                if (button === Qt.MiddleButton) {
                                    item.secondaryActivate();
                                } else if (button === Qt.RightButton || item.onlyMenu) {
                                    if (item.hasMenu) {
                                        const p = entry.mapToItem(null, point.position.x, point.position.y);
                                        root.menuOpen = true;
                                        menu.handle = item.menu;
                                        menu.popupAt(entry.QsWindow.window, p.x, p.y);
                                    }
                                } else {
                                    item.activate();
                                }
                            }
                        }

                        WheelHandler {
                            onWheel: event => entry.modelData.scroll(event.angleDelta.y, false)
                        }
                    }
                }
            }
        }

        // #custom-tray-arrow: padding 4px 12px 4px 9px. Colours from state.css.
        handle: Item {
            height: parent.height
            implicitWidth: bell.implicitWidth + 21

            Glyph {
                id: bell

                x: 9
                anchors.verticalCenter: parent.verticalCenter
                text: G.bell[Notifs.bellState] || G.bell["none"]
                color: {
                    switch (Notifs.bellState) {
                    case "notification":
                    case "dnd-notification":
                    case "inhibited-notification":
                        return Theme.warning;
                    case "dnd-none":
                    case "inhibited-none":
                        return Theme.success;
                    case "dnd-inhibited-none":
                    case "dnd-inhibited-notification":
                        return Theme.error;
                    default:
                        return hover.hovered ? Theme.primaryFixedDim : Theme.primary;
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: 150
                    }
                }
            }

            HoverHandler {
                id: hover
            }

            TapHandler {
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onTapped: (point, button) => {
                    if (button === Qt.RightButton)
                        Notifs.dnd = !Notifs.dnd;
                    else
                        Panel.toggle();
                }
            }
        }
    }
}
