pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The carousel's state: themes or wallpapers, which one is centred, and how
// to apply it. Rows come from bin/gallery-items; applying runs the same
// theme-set / wall-set the GTK pickers ran.
Singleton {
    id: root

    property bool open: false
    property string mode: "theme"      // theme | wall
    property var items: []
    property int index: 0
    property bool loading: false

    readonly property string bin: Quickshell.env("HOME") + "/.config/quickshell/bin/gallery-items"
    readonly property string themeBin: Quickshell.env("HOME") + "/.config/theme/bin"

    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = [];
                for (const line of text.split("\n")) {
                    if (!line)
                        continue;
                    const f = line.split("\t");
                    rows.push({
                        key: f[0],
                        name: f[1],
                        thumb: f[2],
                        current: f[3] === "1",
                        palette: f.length > 4 ? f.slice(4).map(h => "#" + h) : []
                    });
                }
                root.items = rows;
                const cur = rows.findIndex(r => r.current);
                root.index = cur >= 0 ? cur : 0;
                root.loading = false;
            }
        }
    }

    function show(m) {
        if (open && mode === m) {
            open = false;
            return;
        }
        mode = m;
        items = [];
        loading = true;
        lister.command = [bin, m];
        lister.running = true;
        open = true;
    }

    // Circular: past the last item comes the first again.
    function move(d) {
        const n = items.length;
        if (n)
            index = ((index + d) % n + n) % n;
    }

    function apply() {
        const it = items[index];
        open = false;
        if (!it || it.current)
            return;
        Quickshell.execDetached(mode === "theme" ? [themeBin + "/theme-set", it.key] : [themeBin + "/wall-set", it.key]);
    }
}
