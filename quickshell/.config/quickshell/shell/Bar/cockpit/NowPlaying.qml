import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G

// group/nowplaying: round album art and "title  ·  artist".
//
// The text follows waybar's mpris module with this bar's settings:
// title-len 18, artist-len 10, dynamic-len 20, title before artist, and the
// artist dropped entirely -- not truncated further -- when both do not fit.
Pill {
    id: root

    padL: 5
    padR: 10

    // The player waybar would show: the one that most recently started
    // playing. playerctld is skipped because it only mirrors another player.
    property var current: null

    readonly property var players: Mpris.players.values.filter(p => p.dbusName.indexOf("playerctld") === -1)
    readonly property var player: {
        if (current && players.indexOf(current) !== -1)
            return current;
        const playing = players.filter(p => p.isPlaying);
        return playing.length ? playing[0] : players.length ? players[0] : null;
    }

    Instantiator {
        model: root.players

        Connections {
            required property var modelData
            target: modelData

            function onPlaybackStateChanged() {
                if (modelData.isPlaying)
                    root.current = modelData;
            }
        }
    }

    readonly property bool stopped: !player || player.playbackState === MprisPlaybackState.Stopped
    readonly property bool playing: player ? player.isPlaying : false

    // Display columns, the way waybar counts them: wide characters are two,
    // combining marks none.
    function cols(s) {
        let n = 0;
        for (const ch of s) {
            if (/\p{M}/u.test(ch))
                continue;
            n += /[ᄀ-ᅟ⺀-꓏가-힣豈-﫿︰-﹏＀-｠￠-￦]/.test(ch) ? 2 : 1;
        }
        return n;
    }

    function trunc(s, max) {
        if (cols(s) <= max)
            return s;
        let out = "", n = 0;
        for (const ch of s) {
            const w = cols(ch);
            if (n + w > max - 1)
                break;
            out += ch;
            n += w;
        }
        return out + "…";
    }

    readonly property string label: {
        if (stopped)
            return "";
        const title = trunc(player.trackTitle || "", 18);
        const artist = trunc(player.trackArtist || "", 10);
        // waybar's own arithmetic, quirk included: the budget is dynamic-len
        // plus one separator, the artist is charged a separator, and the
        // title is not -- upstream adds the title's separator to the album by
        // mistake. "Lovely Day  ·  Bill With…" is 25 columns and fits only
        // because of that, so it is reproduced rather than corrected.
        const sep = cols(G.mprisSep);
        const budget = 20 + sep;
        let used = 0, showTitle = false, showArtist = false;
        if (title && cols(title) <= budget) {
            showTitle = true;
            used += cols(title);
        }
        if (artist && used + cols(artist) + sep <= budget)
            showArtist = true;
        return [showTitle ? title : "", showArtist ? artist : ""].filter(s => s).join(G.mprisSep);
    }

    onClicked: button => Quickshell.execDetached(["playerctl", button === Qt.RightButton ? "next" : button === Qt.MiddleButton ? "previous" : "play-pause"])

    Tip {
        item: root
        active: root.hovered && root.label !== ""
        x: root.pointerX
        y: root.pointerY
        text: {
            const p = root.player;
            if (!p)
                return "";
            const status = p.playbackState === MprisPlaybackState.Playing ? "Playing" : p.playbackState === MprisPlaybackState.Paused ? "Paused" : "Stopped";
            return G.mprisTip.replace("{player}", p.identity || "").replace("{status}", status).replace("{title}", p.trackTitle || "").replace("{artist}", p.trackArtist || "").replace("{album}", p.trackAlbum || "");
        }
    }

    // The art itself comes from the script waybar ran for image#art, so it is
    // the same cached, circle-cropped PNG -- drawing the cover here and
    // clipping it gave a visibly flatter picture than the one being replaced.
    // What changes is when it runs: on a track or state change, not every two
    // seconds whether anything happened or not.
    property string artPath: ""

    readonly property string artKey: player ? [player.dbusName, player.trackArtUrl, player.trackTitle, player.playbackState].join("|") : ""
    onArtKeyChanged: artDebounce.restart()

    Timer {
        id: artDebounce
        interval: 150
        onTriggered: artProc.running = true
    }

    // A cover that is still downloading is not there on the first ask.
    Timer {
        interval: 2000
        running: !root.stopped && root.artPath === ""
        repeat: true
        onTriggered: artProc.running = true
    }

    Process {
        id: artProc
        command: ["sh", "-c", "~/.config/hypr/scripts/waybar-art.sh"]
        stdout: StdioCollector {
            onStreamFinished: root.artPath = text.split("\n")[0].trim()
        }
    }

    // #image: margin-right 8, and nothing at all when there is no art.
    Item {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.artPath !== ""
        implicitWidth: 17 + 8
        implicitHeight: 17

        Image {
            width: 17
            height: 17
            source: root.artPath ? "file://" + root.artPath : ""
            sourceSize: Qt.size(128, 128)
            smooth: true
            mipmap: true
        }
    }

    // #mpris: padding-right 2.
    Item {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.label !== ""
        implicitWidth: trackText.implicitWidth + 2
        implicitHeight: trackText.implicitHeight

        Txt {
            id: trackText
            text: root.label
            color: root.playing ? Theme.primary : Theme.onSecondaryFixedVariant
        }
    }
}
