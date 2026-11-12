import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "root:/Config"
import "root:/Notifications"
import "root:/Widgets"

// swaync's mpris widget: one card per player in a carousel, the album art
// blurred behind it, 64px art, title and artist, previous / play / next, and
// arrows and dots when there is more than one player. Hidden when nothing is
// registered (autohide), and the carousel loops.
Rectangle {
    id: root

    readonly property var players: Mpris.players.values.filter(p => p.dbusName.indexOf("playerctld") === -1)
    property int index: 0
    readonly property var player: players.length ? players[Math.min(index, players.length - 1)] : null

    visible: players.length > 0
    width: parent ? parent.width : 360
    height: 217.5
    radius: Look.radiusTile
    color: Look.bgWidget
    border.width: 1
    border.color: Look.borderGlass

    function step(d) {
        const n = players.length;
        if (n > 1)
            index = (index + d + n) % n;
    }

    // The player card.
    Item {
        id: card

        x: 66.7
        y: 31.7
        width: parent.width - 133.4
        height: 141.7

        ClippingRectangle {
            anchors.fill: parent
            radius: Style.rMedium
            color: Theme.surfaceContainerLowest

            Image {
                id: bg
                anchors.fill: parent
                source: root.player ? root.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                visible: false
                asynchronous: true
            }

            MultiEffect {
                anchors.fill: parent
                source: bg
                blurEnabled: true
                blur: 1.0
                blurMax: 48
                brightness: -0.25
                visible: bg.status === Image.Ready
            }
        }

        ClippingRectangle {
            id: art
            x: 18
            y: 18
            width: 64
            height: 64
            radius: Style.rSmall
            color: "transparent"

            Image {
                anchors.fill: parent
                source: root.player ? root.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            IconImage {
                anchors.fill: parent
                visible: !root.player || !root.player.trackArtUrl
                source: root.player && root.player.desktopEntry ? Quickshell.iconPath(root.player.desktopEntry, true) : ""
            }
        }

        Column {
            x: art.x + art.width + 14
            anchors.verticalCenter: art.verticalCenter
            width: card.width - x - 12
            spacing: 2

            Txt {
                text: root.player ? (root.player.trackTitle || root.player.identity || "Media Player") : ""
                family: Look.font
                px: 13
                weight: 700
                styleName: "Bold"
                color: Look.textPrimary
                wrapWidth: parent.width
                maxLines: 1
            }

            Txt {
                visible: text !== ""
                text: root.player ? (root.player.trackArtist || "") : ""
                family: Look.font
                px: 11
                weight: 400
                color: Look.textSecondary
                wrapWidth: parent.width
                maxLines: 1
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 94
            spacing: 14

            component Ctl: Rectangle {
                id: ctl
                property string glyph
                property bool on: true
                signal hit
                width: 30
                height: 30
                radius: 15
                color: h.hovered && on ? Look.hoverDim : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: ctl.glyph
                    font.family: Fonts.symbols
                    font.pixelSize: 16
                    color: !ctl.on ? Look.a(Look.textSecondary, 0.4) : h.hovered ? Look.textPrimary : Look.textSecondary
                }
                HoverHandler {
                    id: h
                }
                TapHandler {
                    enabled: ctl.on
                    onTapped: ctl.hit()
                }
            }

            Ctl {
                glyph: "\u{F045F}"
                on: root.player ? root.player.canGoPrevious : false
                onHit: root.player.previous()
            }
            Ctl {
                glyph: root.player && root.player.isPlaying ? "\u{F03E4}" : "\u{F040A}"
                on: root.player ? root.player.canTogglePlaying : false
                onHit: root.player.togglePlaying()
            }
            Ctl {
                glyph: "\u{F0211}"
                on: root.player ? root.player.canGoNext : false
                onHit: root.player.next()
            }
        }
    }

    component Arrow: Item {
        id: arr
        property string glyph
        signal hit
        width: 40
        height: 40
        Text {
            anchors.centerIn: parent
            text: arr.glyph
            font.family: Fonts.symbols
            font.pixelSize: 20
            color: Look.textPrimary
        }
        TapHandler {
            onTapped: arr.hit()
        }
    }

    Arrow {
        visible: root.players.length > 1
        x: 16
        anchors.verticalCenter: card.verticalCenter
        glyph: "\u{F0141}"
        onHit: root.step(-1)
    }

    Arrow {
        visible: root.players.length > 1
        x: parent.width - 56
        anchors.verticalCenter: card.verticalCenter
        glyph: "\u{F0142}"
        onHit: root.step(1)
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: card.y + card.height + 26
        spacing: 9
        visible: root.players.length > 1

        Repeater {
            model: root.players.length

            Rectangle {
                required property int index
                width: 6.5
                height: 6.5
                radius: 3.25
                color: index === root.index ? Look.textPrimary : Look.textDim
            }
        }
    }

    WheelHandler {
        onWheel: e => root.step(e.angleDelta.y > 0 ? -1 : 1)
    }
}
