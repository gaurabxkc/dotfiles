import QtQuick
import Quickshell.Services.Mpris
import "root:/Config"

// Now playing. The slab it sits in exists only while this does.
//
// Same player-selection rule as the capsule bar's media module, and for the
// same reason: a browser that stays registered as an MPRIS player after
// playback ends reports Stopped with no metadata, and the capsule bar drew a
// styled pill around nothing. Picking a player that has something to say is
// what stops an empty slab floating on the desktop all evening.
Row {
    id: root

    spacing: 9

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

    // The whole media slab exists only while this is true -- see the `present`
    // protocol note at the top of Slab.qml.
    readonly property bool present: player !== null

    visible: present

    // The three-bar equaliser, kept from the capsule bar because it is the one
    // piece of that design worth carrying over -- it says "playing" at a glance
    // without a word of text. It was never audio-reactive there either; the
    // shell script cycled a fixed pattern, so these are animations rather than
    // a spectrum pretending to be one.
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        height: 13

        Repeater {
            model: 3

            Rectangle {
                required property int index

                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 4
                radius: 1.5
                color: root.playing ? Theme.primary : Theme.outlineVariant

                SequentialAnimation on height {
                    running: root.playing
                    loops: Animation.Infinite

                    NumberAnimation {
                        to: 13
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
            return s.length > 38 ? s.substring(0, 37) + "…" : s;
        }
        color: root.playing ? Theme.onSurface : Theme.onSurfaceVariant
        font.family: Fonts.ui
        font.pointSize: Fonts.size
        font.weight: Fonts.weight
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: if (root.player)
            root.player.togglePlaying()
    }
}
