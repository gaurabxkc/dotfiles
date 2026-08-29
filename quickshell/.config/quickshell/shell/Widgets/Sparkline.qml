import QtQuick
import "root:/Config"

// A rolling history of one value, drawn as a filled area.
//
// The bar has never had one of these, because waybar had no drawing surface --
// the closest it got was the media equaliser, which was 231 lines of bash
// emitting block-element glyphs at ~5.5fps because a repaint was the only
// animation clock on offer. Here it is a Canvas over a fixed-length ring
// buffer, repainted only when a sample arrives.
//
// `push` is the entire interface: the owner samples on whatever timer suits it
// and this keeps the last `samples` of them. Autoscaling is to the window's own
// peak rather than to an absolute ceiling, because network throughput has no
// meaningful ceiling -- a scale that fits a 300 Mb/s burst makes idle traffic
// an invisible flat line, which is the state you actually look at this in.
Canvas {
    id: root

    property int samples: 40
    property color tint: Theme.primary

    // Never scale to less than this, or sensor noise on an idle interface
    // fills the whole box and reads as heavy traffic.
    property real floorPeak: 1

    property var history: []
    readonly property real peak: {
        let m = floorPeak;
        for (const v of history)
            if (v > m)
                m = v;
        return m;
    }

    implicitWidth: 56
    implicitHeight: 16

    function push(v) {
        const h = history.slice(-(samples - 1));
        h.push(Math.max(0, v));
        history = h;
        requestPaint();
    }

    function clear() {
        history = [];
        requestPaint();
    }

    onTintChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const n = history.length;
        if (n < 2)
            return;

        // Right-aligned: the newest sample sits at the right edge and the trace
        // grows leftward, so a partly-filled buffer does not stretch.
        const step = width / (samples - 1);
        const x0 = width - (n - 1) * step;
        const y = i => height - 1 - (history[i] / peak) * (height - 2);

        ctx.beginPath();
        ctx.moveTo(x0, y(0));
        for (let i = 1; i < n; i++)
            ctx.lineTo(x0 + i * step, y(i));

        // Stroke first, then close the same path down to the baseline and fill
        // it -- one path, so the fill can never disagree with the line.
        ctx.strokeStyle = tint;
        ctx.lineWidth = 1.5;
        ctx.lineJoin = "round";
        ctx.stroke();

        ctx.lineTo(x0 + (n - 1) * step, height);
        ctx.lineTo(x0, height);
        ctx.closePath();
        ctx.fillStyle = Qt.rgba(tint.r, tint.g, tint.b, 0.18);
        ctx.fill();
    }
}
