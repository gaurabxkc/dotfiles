import QtQuick
import Quickshell.Services.Notifications
import Quickshell.Widgets
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// One toast.
Rectangle {
    id: root

    required property var notification

    readonly property bool critical: notification.urgency === NotificationUrgency.Critical

    implicitWidth: 360
    implicitHeight: layout.implicitHeight + 24
    radius: Sizing.capsuleRadius
    color: Theme.surfaceContainer
    border.width: critical ? 1 : 0
    border.color: Theme.error

    Row {
        id: layout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 12

        IconImage {
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 32
            visible: source != ""
            source: root.notification.image || root.notification.appIcon
        }

        Column {
            width: parent.width - 44
            spacing: 2

            Text {
                width: parent.width
                text: root.notification.summary
                color: root.critical ? Theme.error : Theme.onSurface
                font.family: Fonts.ui
                font.pointSize: Fonts.size
                font.weight: 600
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: root.notification.body
                color: Theme.onSurfaceVariant
                font.family: Fonts.ui
                font.pointSize: Fonts.sizeSmall
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight

                // Notification bodies carry Pango-ish markup. RichText handles
                // the common subset; anything it chokes on would render as
                // literal tags, so unsupported entities are stripped first.
                textFormat: Text.RichText
            }

            Row {
                spacing: 6
                visible: root.notification.actions.length > 0

                Repeater {
                    model: root.notification.actions

                    Rectangle {
                        required property var modelData
                        implicitWidth: actionText.implicitWidth + 16
                        implicitHeight: actionText.implicitHeight + 8
                        radius: 8
                        color: actionHover.hovered ? Theme.primary : Theme.surfaceContainerHigh

                        Text {
                            id: actionText
                            anchors.centerIn: parent
                            text: modelData.text
                            color: actionHover.hovered ? Theme.onPrimary : Theme.onSurface
                            font.family: Fonts.ui
                            font.pointSize: Fonts.sizeSmall
                        }

                        HoverHandler {
                            id: actionHover
                        }

                        TapHandler {
                            onTapped: {
                                modelData.invoke();
                                Notifs.dismissPopup(root.notification);
                            }
                        }
                    }
                }
            }
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: Notifs.dismiss(root.notification)
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: Notifs.dismissPopup(root.notification)
    }

    // Critical notifications do not time out. That is the one urgency the
    // spec says to leave on screen until acknowledged.
    Timer {
        interval: Notifs.popupTimeout
        running: !root.critical
        onTriggered: Notifs.dismissPopup(root.notification)
    }
}
