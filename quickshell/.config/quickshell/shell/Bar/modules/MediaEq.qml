import QtQuick
import Quickshell.Services.Mpris
import "root:/Config"
import "root:/Widgets"

// Now playing, with the three-bar equaliser.
//
// This replaces waybar-media.sh entirely -- 231 lines of bash that ran
// continuously, emitting JSON at ~5.5fps to hand-animate these bars because
// waybar's repaint was the only animation clock available.
//
// The two problems that script was written to solve both evaporate here. A
// browser that stays registered as an MPRIS player after playback ends reported
// Stopped with no metadata, and waybar painted a styled capsule around nothing;
// `visible` on a real player list fixes that. And status was not exposed as a
// CSS class, so the capsule could not be coloured by state; here it is a
// property binding.
//
// The bars were never audio-reactive -- the script cycled a fixed pattern -- so
// they are reproduced as animations rather than pretending to be a spectrum.
Capsule {
    id: root

    spacing: 8

    // A player is only worth showing if it has something to say. Stopped
    // players with no title are exactly the stale-capsule case.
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

    readonly property bool playing: player ? player.isPlaying : false

    visible: player !== null

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        height: 14

        Repeater {
            model: 3

            Rectangle {
                required property int index
                width: 3
                radius: 1.5
                color: root.playing ? Theme.primary : Theme.outlineVariant
                anchors.verticalCenter: parent.verticalCenter
                height: 4

                SequentialAnimation on height {
                    running: root.playing
                    loops: Animation.Infinite

                    NumberAnimation {
                        to: 14
                        duration: 300 + index * 110
                        easing.type: Easing.InOutSine
                    }

                    NumberAnimation {
                        to: 4
                        duration: 300 + index * 110
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (!root.player)
                return "";
            const t = root.player.trackTitle || "";
            const a = root.player.trackArtist || "";
            const s = a ? a + " — " + t : t;
            return s.length > 40 ? s.substring(0, 39) + "…" : s;
        }
        color: root.playing ? Theme.secondaryFixedDim : Theme.outlineVariant
        font.family: Fonts.ui
        font.pointSize: Fonts.size
        font.weight: Fonts.weight
    }

    Tip {
        item: root
        active: root.hovered
        text: {
            if (!root.player)
                return "";
            const parts = [];
            if (root.player.trackTitle)
                parts.push("<b>" + root.player.trackTitle + "</b>");
            if (root.player.trackArtist)
                parts.push(root.player.trackArtist);
            if (root.player.trackAlbum)
                parts.push(root.player.trackAlbum);
            parts.push("");
            parts.push(root.playing ? "Playing" : "Paused");
            return parts.join("<br>");
        }
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: if (root.player)
            root.player.togglePlaying()
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: if (root.player && root.player.canGoNext)
            root.player.next()
    }

    TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: if (root.player && root.player.canGoPrevious)
            root.player.previous()
    }
}
