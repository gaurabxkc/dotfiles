pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default sink and source.
//
// PwObjectTracker is mandatory, not decorative: an untracked PwNode never has
// its audio properties populated, and the failure is a silent zero rather than
// an error. Every node whose volume is read anywhere has to be in this list.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : true
    readonly property bool sourceMuted: source && source.audio ? source.audio.muted : true
    readonly property string sinkName: sink ? (sink.nickname || sink.description || sink.name) : ""

    // The sink's own icon hint, so headphones read as headphones.
    readonly property bool headphones: {
        const n = sinkName.toLowerCase();
        return n.indexOf("head") !== -1 || n.indexOf("hdmi") === -1 && n.indexOf("bluez") !== -1;
    }

    // Application streams, for the control centre's per-app volume list.
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink)

    PwObjectTracker {
        objects: {
            const list = [];
            if (root.sink)
                list.push(root.sink);
            if (root.source)
                list.push(root.source);
            return list.concat(root.streams);
        }
    }

    function setVolume(v) {
        if (sink && sink.audio)
            sink.audio.volume = Math.max(0, Math.min(1, v));
    }

    function toggleMute() {
        if (sink && sink.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function toggleSourceMute() {
        if (source && source.audio)
            source.audio.muted = !source.audio.muted;
    }
}
