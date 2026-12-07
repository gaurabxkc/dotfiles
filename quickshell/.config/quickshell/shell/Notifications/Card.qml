import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// One notification, as swaync's tokens/notification.css drew it. The same
// card is the toast and the entry in the panel; `inPanel` adds the time and
// keeps the close button.
//
//   .notification   padding 12 14, bg-tile, 1px border-subtle, radius 12
//   .summary        16px semibold, margin-left 4
//   .body           13px, line-height 1.5, on-surface-variant
//   image           48px, radius 8
//   progressbar     6px, accent on outline, margin 6 4 2 4
//   action          11px semibold, accent on accent-dim, radius 10
//   critical        error-container, border and glow in error
Item {
    id: root

    required property var entry
    property bool inPanel: false
    // False on the top card of a closed group, where a click opens the group.
    property bool defaultOnClick: true
    property real cardWidth: 353.3

    readonly property var n: entry.n
    readonly property bool critical: entry.critical
    readonly property var hints: n.hints || {}
    readonly property bool hasValue: hints.value !== undefined && hints.value !== null
    readonly property real value: hasValue ? Math.max(0, Math.min(100, Number(hints.value))) / 100 : 0
    // GTK prefers an icon's -symbolic variant where the theme has one and
    // draws it in the text colour, which is how swaync showed them.
    // notify-send -i <name> arrives as both the app icon and an image of
    // the form image://icon/<name>; either way it is a theme name.
    readonly property string iconName: {
        const img = n.image || "";
        if (img.startsWith("image://icon/"))
            return img.slice(13);
        const ic = n.appIcon || "";
        return !img && ic && !ic.startsWith("/") && ic.indexOf("://") === -1 ? ic : "";
    }
    readonly property string symbolicSource: iconName && !iconName.endsWith("-symbolic") ? Quickshell.iconPath(iconName + "-symbolic", true) : ""
    readonly property string iconSource: {
        if (symbolicSource)
            return symbolicSource;
        if (iconName)
            return Quickshell.iconPath(iconName, true);
        const img = n.image || "";
        if (img)
            return img;
        const ic = n.appIcon || "";
        if (!ic)
            return "";
        if (symbolicSource)
            return symbolicSource;
        return ic.startsWith("/") ? "file://" + ic : (ic.indexOf("://") !== -1 ? ic : Quickshell.iconPath(ic, true));
    }
    readonly property bool hasIcon: iconSource !== ""
    // Decided from the text, never from a child's own `visible`: a parent that
    // hides when its child is hidden can lock both of them off for good.
    readonly property string bodyText: (n.body || "").replace(/<[^>]*>/g, "")
    readonly property bool hovered: hover.hovered

    signal closeRequested
    signal activated

    // Swipe sideways to dismiss, by finger (or a mouse drag). Past a third of
    // the card it flies off and closes; short of that it springs back.
    property real swipeX: 0
    readonly property bool swiping: swipe.active
    readonly property real swipeFade: 1 - Math.min(1, Math.abs(swipeX) / cardWidth) * 0.8
    Behavior on swipeX {
        enabled: !swipe.active
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }
    onSwipeXChanged: if (!swipe.active && Math.abs(swipeX) >= cardWidth)
        root.closeRequested()

    implicitWidth: cardWidth
    implicitHeight: box.height

    // box-shadow: 0 2px 12px rgba(0,0,0,.28) on a card, and the critical
    // glow: 0 4px 20px error at .35.
    RectangularShadow {
        anchors.fill: box
        opacity: root.swipeFade
        offset.y: root.critical ? 4 : 2
        blur: root.critical ? 20 : 12
        radius: box.radius
        color: root.critical ? Look.shadowCritical : Qt.rgba(0, 0, 0, root.hovered ? 0.40 : 0.28)
    }

    Rectangle {
        id: box

        x: root.swipeX
        opacity: root.swipeFade
        width: root.cardWidth
        height: content.implicitHeight + 24 + 2
        radius: Look.radiusTile
        color: root.critical ? (root.hovered ? Look.bgCriticalHover : Look.bgCritical) : (root.hovered ? Look.bgTileHover : Look.bgTile)
        border.width: 1
        border.color: root.critical ? Look.borderCritical : root.hovered ? Look.borderGlass : Look.borderSubtle

        Behavior on color {
            ColorAnimation {
                duration: Look.mid
            }
        }

        Column {
            id: content

            x: 15
            y: 11.5
            width: box.width - 30
            spacing: 0

            Row {
                width: parent.width
                spacing: 6

                Item {
                    visible: root.hasIcon
                    width: 50
                    height: 48
                    anchors.verticalCenter: parent.verticalCenter

                    ClippingRectangle {
                        x: 2
                        width: 48
                        height: 48
                        radius: Style.rSmall
                        color: "transparent"

                        IconImage {
                            id: iconImg
                            anchors.fill: parent
                            source: root.iconSource
                            layer.enabled: root.symbolicSource !== ""
                            layer.effect: MultiEffect {
                                colorization: 1
                                colorizationColor: Look.textPrimary
                                brightness: 1
                            }
                        }
                    }
                }

                Column {
                    width: parent.width - (root.hasIcon ? 56 : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Item {
                        width: parent.width
                        height: summary.implicitHeight + 6

                        Glyphed {
                            id: summary
                            x: 4
                            y: 4
                            width: parent.width - 4 - (root.inPanel ? time.implicitWidth + 30 : 0)
                            text: root.n.summary
                            px: 16
                            weight: 600
                            styleName: "Semibold"
                            color: Look.textPrimary
                        }

                        Txt {
                            id: time
                            visible: root.inPanel
                            anchors.right: parent.right
                            anchors.rightMargin: 26
                            y: 2
                            text: Notifs.ago(root.entry.time)
                            px: 10
                            weight: 700
                            styleName: "Bold"
                            family: Look.font
                            color: Look.textDim
                        }
                    }

                    // Pango splits a line-height's extra space above and below
                        // the line; Qt puts all of it below. This puts the top
                        // half back, plus the summary's 2px margin-bottom.
                    Item {
                        visible: root.bodyText !== ""
                        width: 1
                        height: 5.8
                    }

                    Item {
                        visible: root.bodyText !== ""
                        width: parent.width
                        // Qt leaves the whole extra line height under the last
                        // line; Pango leaves half. Trimmed to match.
                        height: body.implicitHeight - 4

                    Txt {
                        id: body
                        x: 4
                        text: root.bodyText
                        px: 13
                        family: Look.font
                        weight: 400
                        lineFactor: 1.5
                        wrapWidth: parent.width - 4
                        maxLines: root.inPanel ? 3 : 5
                        color: Look.textSecondary
                    }
                    }

                    // progressbar: margin 6 4 2 4, 6px tall, measured 22px below
                    // the summary line.
                    Item {
                        visible: root.hasValue
                        width: parent.width
                        height: 22

                        Rectangle {
                            x: 4
                            y: 14
                            width: parent.width - 8
                            height: 6
                            radius: 3
                            color: Look.textDim

                            Rectangle {
                                width: parent.width * root.value
                                height: parent.height
                                radius: 3
                                color: Look.accent

                                Behavior on width {
                                    NumberAnimation {
                                        duration: 120
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Actions share the row equally, as swaync's did.
            // "default" is the click-on-card action (freedesktop spec), so
            // it gets no button of its own.
            Row {
                id: actionRow
                readonly property var shown: root.n.actions.filter(a => a.identifier !== "default")
                visible: shown.length > 0
                width: parent.width
                topPadding: 8
                spacing: 6

                Repeater {
                    model: actionRow.shown

                    Rectangle {
                        id: btn

                        required property var modelData

                        width: (content.width - 6 * (actionRow.shown.length - 1)) / actionRow.shown.length
                        height: label.implicitHeight + 12
                        radius: Look.radiusBtn
                        color: btnHover.hovered ? Look.accentHover : Look.accentDim
                        border.width: 1
                        border.color: btnHover.hovered ? Look.accent : Look.borderGlass

                        Txt {
                            id: label
                            anchors.centerIn: parent
                            text: btn.modelData.text
                            px: 11
                            weight: 600
                            styleName: "Semibold"
                            family: Look.font
                            color: Look.accent
                        }

                        HoverHandler {
                            id: btnHover
                        }

                        TapHandler {
                            onTapped: {
                                btn.modelData.invoke();
                                root.activated();
                            }
                        }
                    }
                }
            }
        }

        // close-button: 22px, round, dim; red on hover. Shown on hover.
        Rectangle {
            visible: root.hovered
            x: box.width - width - 6
            y: 6
            width: 22
            height: 22
            radius: 11
            color: closeHover.hovered ? Qt.rgba(1, 0.31, 0.39, 0.18) : "transparent"

            Text {
                anchors.centerIn: parent
                text: "\u{F0156}"
                font.family: Fonts.symbols
                font.pixelSize: 13
                color: closeHover.hovered ? Qt.rgba(1, 0.43, 0.47, 0.95) : Look.textDim
            }

            HoverHandler {
                id: closeHover
            }

            TapHandler {
                onTapped: root.closeRequested()
            }
        }
    }

    HoverHandler {
        id: hover
    }

    DragHandler {
        id: swipe
        target: null
        yAxis.enabled: false
        // Let the panel's notification list still scroll vertically.
        dragThreshold: 12
        onTranslationChanged: if (active)
            root.swipeX = translation.x
        onActiveChanged: if (!active)
            root.swipeX = Math.abs(root.swipeX) > root.cardWidth / 3 ? (root.swipeX > 0 ? 1 : -1) * root.cardWidth * 1.05 : 0
    }

    // A click on the card is the default action, then it goes away.
    TapHandler {
        onTapped: {
            const def = root.n.actions.find(a => a.identifier === "default");
            if (def && root.defaultOnClick)
                def.invoke();
            root.activated();
        }
    }
}
