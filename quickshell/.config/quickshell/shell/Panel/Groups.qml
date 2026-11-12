import QtQuick
import Quickshell
import "root:/Config"
import "root:/Services"
import "root:/Notifications"
import "root:/Widgets"

// The notification list, grouped by app as swaync grouped it.
//
// A group of one is just the card on its tile. A group of several shows the
// newest card with the edges of two more stacked under it; a click opens the
// group, which then shows a header with the app's name and a button that
// clears it.
Flickable {
    id: root

    contentHeight: col.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    property var expanded: ({})

    Column {
        id: col

        width: root.width
        spacing: 10

        Repeater {
            model: ScriptModel {
                values: Notifs.groups
                objectProp: "key"
            }

            Rectangle {
                id: group

                required property var modelData
                readonly property var entries: modelData.entries
                readonly property bool many: entries.length > 1
                readonly property bool open: !!root.expanded[modelData.key]

                // Measured off swaync: groups 31.7px in from the panel edge,
                // cards 14px inside them, 16px above the card, room for the
                // stacked edges below. A closed group of several takes
                // .notification-group.collapsed's lighter bg-widget.
                x: 31.7
                width: col.width - 63.4
                height: inner.implicitHeight + 16 + (many && !open ? 32 : 16)
                radius: Look.radiusTile
                color: many && !open ? Look.bgWidget : Look.bgTile

                Column {
                    id: inner

                    x: 0
                    y: 16
                    width: parent.width
                    spacing: 6

                    // Header, only for an opened group.
                    Item {
                        visible: group.many && group.open
                        width: parent.width
                        height: 24

                        Txt {
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: (group.modelData.app || "").toUpperCase()
                            family: Look.font
                            px: 10
                            weight: 700
                            styleName: "Bold"
                            color: Look.textDim
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u{F0156}"
                            font.family: Fonts.symbols
                            font.pixelSize: 13
                            color: clearHover.hovered ? Look.textPrimary : Look.textDim
                            HoverHandler {
                                id: clearHover
                            }
                            TapHandler {
                                onTapped: Notifs.dismissApp(group.modelData.app)
                            }
                        }

                        TapHandler {
                            onTapped: {
                                const e = Object.assign({}, root.expanded);
                                delete e[group.modelData.key];
                                root.expanded = e;
                            }
                        }
                    }

                    Repeater {
                        model: ScriptModel {
                            values: group.open ? group.entries : group.entries.slice(0, 1)
                        }

                        Item {
                            id: slot
                            required property var modelData
                            width: inner.width
                            height: card.implicitHeight

                            // The two stacked edges behind a closed group.
                            Repeater {
                                model: group.many && !group.open ? 2 : 0
                                Rectangle {
                                    required property int index
                                    x: 14 + 9 * (index + 1)
                                    y: card.implicitHeight - 12 + 8.5 * (index + 1)
                                    z: -1 - index
                                    width: card.cardWidth - 18 * (index + 1)
                                    height: 12
                                    radius: Look.radiusTile
                                    color: Look.bgTile
                                    border.width: 1
                                    border.color: Look.borderSubtle
                                }
                            }

                            Card {
                                id: card
                                x: 14
                                entry: slot.modelData
                                inPanel: true
                                defaultOnClick: !(group.many && !group.open)
                                cardWidth: inner.width - 28
                                onCloseRequested: Notifs.dismiss(slot.modelData)
                                onActivated: {
                                    if (group.many && !group.open) {
                                        const e = Object.assign({}, root.expanded);
                                        e[group.modelData.key] = true;
                                        root.expanded = e;
                                    } else {
                                        Notifs.dismiss(slot.modelData);
                                        Panel.open = false;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // notification-placeholder: centred, 12px, dim.
    Column {
        visible: Notifs.count === 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: 24
        spacing: 8

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "\u{F009A}"
            font.family: Fonts.symbols
            font.pixelSize: 40
            color: Look.textDim
        }

        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "No Notifications"
            family: Look.font
            px: 12
            weight: 500
            color: Look.textDim
        }
    }
}
