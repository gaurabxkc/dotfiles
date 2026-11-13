pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/Fmt.js" as Fmt

// Network throughput.
//
// The one reading the right slab's reveal wants that SysStat does not carry.
// Same shape as SysStat.readCpu(): /proc/net/dev is cumulative since boot, so
// a rate only exists as a delta between two reads, and the first tick
// establishes the baseline and reports nothing.
//
// Two-second interval rather than SysStat's ten: this feeds a sparkline, and a
// 40-sample window at 10s would be a six-minute history, which is a graph of
// the afternoon rather than of what the link is doing now.
Singleton {
    id: root

    // One second while someone is looking, nothing otherwise.
    readonly property int interval: 1000

    // Sampling costs a read of /proc/net/dev every two seconds. A consumer
    // that only needs the rate while it is on screen turns this off the rest
    // of the time; the first sample after it comes back on is discarded as a
    // baseline, since a rate over an unknown gap would be a lie.
    property bool demand: false
    onDemandChanged: if (demand)
        last = null

    property real downRate: 0       // bytes/sec
    property real upRate: 0

    readonly property string downText: Fmt.bytes(downRate) + "/s"
    readonly property string upText: Fmt.bytes(upRate) + "/s"

    // Emitted after each successful sample so a sparkline can push exactly one
    // point per tick, rather than binding to downRate and repainting on every
    // intermediate change.
    signal sampled(real down, real up)

    property var last: null

    // blockLoading, or reload() returns before the read completes and the first
    // text() is empty. That is not a slow start, it is a wrong number: the
    // baseline records rx=0, and the next tick reports the machine's entire
    // since-boot byte count as two seconds of traffic. It showed up as a
    // confident, wrong "455M/s".
    FileView {
        id: devFile
        path: "/proc/net/dev"
        blockLoading: true
    }

    // Loopback is not traffic, and the virtual interfaces a VPN or a container
    // runtime brings up would double-count the same bytes as the physical link
    // they sit on.
    function counted(name) {
        return name !== "lo" && !/^(veth|docker|br-|virbr|tun|tap|wg)/.test(name);
    }

    function sample() {
        devFile.reload();
        const lines = String(devFile.text()).split("\n");
        let rx = 0, tx = 0;
        // Two header lines, then "iface: rx_bytes ... tx_bytes ...".
        for (const line of lines.slice(2)) {
            const m = line.trim().match(/^([^:]+):\s*(.*)$/);
            if (!m || !counted(m[1].trim()))
                continue;
            const f = m[2].trim().split(/\s+/).map(Number);
            if (f.length < 9)
                continue;
            rx += f[0];
            tx += f[8];
        }

        // A baseline of zero across every interface means the read failed rather
        // than that the machine has never sent a byte. Refusing to rate against
        // it costs one tick and avoids a spike the sparkline would then scale
        // everything else against for the next eighty seconds.
        if (rx === 0 && tx === 0)
            return;

        const now = Date.now();
        if (last) {
            const dt = (now - last.t) / 1000;
            // A counter that went backwards means an interface disappeared and
            // took its total with it. Skip the tick rather than draw a spike.
            if (dt > 0 && rx >= last.rx && tx >= last.tx) {
                root.downRate = (rx - last.rx) / dt;
                root.upRate = (tx - last.tx) / dt;
                root.sampled(root.downRate, root.upRate);
            }
        }
        last = { rx: rx, tx: tx, t: now };
    }

    Timer {
        interval: root.interval
        running: root.demand
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }
}
