import QtQuick
import Quickshell.Services.Mpris
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// Transport and a scrubber for whatever the media slab is showing.
//
// The capsule bar put prev/play/next on left/right/middle click of the pill,
// which worked but was undiscoverable and had nowhere to put a position. Here
// they are buttons, and the track has a bar you can drag.
Column {
    id: root

    spacing: 10

    readonly property var player: {
        const ps = Mpris.players.values;
        for (const p of ps) {
            if (p.isPlaying)
                return p;
        }
        for (const p of ps) {
            if (p.trackTitle)
                return p;
        }
        return null;
    }

    readonly property bool present: player !== null

    visible: present

    readonly property int panelWidth: 250

    // MPRIS position does not change reactively -- reading it is always current,
    // but nothing signals the change, so a binding to it never updates. Upstream
    // says to emit positionChanged on a timer, and only while playing: a paused
    // player's position is not moving and polling it is pure wakeups.
    Timer {
        interval: 1000
        running: root.player !== null && root.player.isPlaying && root.player.positionSupported
        repeat: true
        onTriggered: root.player.positionChanged()
    }

    Text {
        width: root.panelWidth
        elide: Text.ElideRight
        text: root.player ? (root.player.trackTitle || "") : ""
        color: Theme.onSurface
        font.family: Fonts.ui
        font.pointSize: Fonts.sizeSmall
        font.weight: Fonts.weight
    }

    Text {
        width: root.panelWidth
        elide: Text.ElideRight
        visible: text !== ""
        text: {
            if (!root.player)
                return "";
            const a = root.player.trackArtist || "";
            const al = root.player.trackAlbum || "";
            return al && al !== a ? a + " · " + al : a;
        }
        color: Theme.onSurfaceVariant
        font.family: Fonts.ui
        font.pointSize: Fonts.sizeSmall - 1
    }

    // The scrubber. Hidden rather than shown dead when the player will not
    // report a position -- a bar pinned at zero reads as a stalled track.
    Item {
        id: scrub

        width: root.panelWidth
        height: 14
        visible: root.player && root.player.positionSupported && root.player.length > 0

        readonly property real fraction: root.player && root.player.length > 0 ? Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 4
            radius: 2
            color: Theme.outlineVariant

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * scrub.fraction
                radius: parent.radius
                color: Theme.primary
            }
        }

        TapHandler {
            enabled: root.player !== null && root.player.canSeek
            onTapped: eventPoint => {
                const f = Math.max(0, Math.min(1, eventPoint.position.x / scrub.width));
                root.player.position = f * root.player.length;
            }
        }
    }

    Row {
        width: root.panelWidth

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.player && root.player.positionSupported ? root.fmt(root.player.position) + " / " + root.fmt(root.player.length) : ""
            color: Theme.onSurfaceVariant
            font.family: Fonts.mono
            font.pointSize: Fonts.sizeSmall - 1
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            height: 1
            width: Math.max(0, root.panelWidth - 96 - controls.implicitWidth)
        }

        Row {
            id: controls

            anchors.verticalCenter: parent.verticalCenter
            spacing: 14

            Icon {
                text: Icons.mediaPrev
                color: root.player && root.player.canGoPrevious ? (prevHover.hovered ? Theme.primary : Theme.secondaryFixedDim) : Theme.outlineVariant
                scale: 0.9

                HoverHandler {
                    id: prevHover
                }

                TapHandler {
                    onTapped: if (root.player && root.player.canGoPrevious)
                        root.player.previous()
                }
            }

            Icon {
                text: root.player && root.player.isPlaying ? Icons.mediaPause : Icons.mediaPlay
                color: playHover.hovered ? Theme.primary : Theme.secondaryFixedDim
                scale: 1.05

                HoverHandler {
                    id: playHover
                }

                TapHandler {
                    onTapped: if (root.player)
                        root.player.togglePlaying()
                }
            }

            Icon {
                text: Icons.mediaNext
                color: root.player && root.player.canGoNext ? (nextHover.hovered ? Theme.primary : Theme.secondaryFixedDim) : Theme.outlineVariant
                scale: 0.9

                HoverHandler {
                    id: nextHover
                }

                TapHandler {
                    onTapped: if (root.player && root.player.canGoNext)
                        root.player.next()
                }
            }
        }
    }

    // mm:ss, and hh:mm:ss only when the track actually runs that long -- a
    // three-minute song showing 00:03:12 wastes the width the scrubber wants.
    function fmt(seconds) {
        const s = Math.max(0, Math.floor(seconds || 0));
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        const ss = s % 60;
        const pad = n => (n < 10 ? "0" + n : "" + n);
        return h > 0 ? h + ":" + pad(m) + ":" + pad(ss) : m + ":" + pad(ss);
    }
}
