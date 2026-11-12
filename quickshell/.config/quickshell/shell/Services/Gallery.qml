pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The Appearance carousel's state: which tab (theme, wallpaper, prompt,
// panel), which card is centred, and how to apply it. Rows come from
// bin/gallery-items and bin/prompt-previews; applying runs the same theme-set
// and wall-set calls the GTK pickers ran.
Singleton {
    id: root

    property bool open: false
    property string mode: "theme"      // theme | wall | prompt | panel
    readonly property var modes: ["theme", "wall", "prompt", "panel"]
    readonly property var titles: ({ theme: "Theme", wall: "Wallpaper", prompt: "Prompt", panel: "Panel" })
    property var items: []
    property int index: 0
    property bool loading: false

    readonly property string bin: Quickshell.env("HOME") + "/.config/quickshell/bin/gallery-items"
    readonly property string themeBin: Quickshell.env("HOME") + "/.config/theme/bin"
    readonly property string promptBin: Quickshell.env("HOME") + "/.config/quickshell/bin/prompt-previews"

    // A load in flight is dropped if the tab changes under it.
    property int generation: 0

    // One process per load, made fresh each time. Reusing a single Process
    // let a listing still running for the previous tab finish into the new
    // one -- the Panel tab came up showing themes.
    Component {
        id: loaderComp

        Process {
            id: proc
            property int gen
            property string forMode
            stdout: StdioCollector {
                onStreamFinished: {
                    if (proc.gen === root.generation)
                        root.ingest(proc.forMode, text);
                    proc.destroy();
                }
            }
        }
    }

    function ingest(m, text) {
        let rows = [];
        if (m === "prompt") {
            let list = [];
            try {
                list = JSON.parse(text);
            } catch (e) {}
            rows = list.map(p => ({ key: p.slug, name: p.name, current: p.current, lines: p.lines, right: p.right, palette: [] }));
        } else {
            for (const line of text.split("\n")) {
                if (!line)
                    continue;
                const f = line.split("\t");
                rows.push(m === "panel" ? {
                    key: f[0],
                    name: f[1],
                    thumb: "",
                    current: f[3] === "1",
                    widgets: (f[4] || "").split(" ").filter(w => w),
                    palette: []
                } : {
                    key: f[0],
                    name: f[1],
                    thumb: f[2],
                    current: f[3] === "1",
                    palette: f.length > 4 ? f.slice(4).map(h => "#" + h) : []
                });
            }
        }
        root.items = rows;
        const cur = rows.findIndex(r => r.current);
        root.index = cur >= 0 ? cur : 0;
        root.loading = false;
    }

    function show(m) {
        if (open && mode === m) {
            open = false;
            return;
        }
        load(m);
        open = true;
    }

    function load(m) {
        mode = m;
        items = [];
        index = 0;
        loading = true;
        generation++;
        loaderComp.createObject(root, {
            gen: generation,
            forMode: m,
            command: m === "prompt" ? [promptBin, "46"] : [bin, m],
            running: true
        });
    }

    // The tabs loop round too.
    function tab(d) {
        const i = modes.indexOf(mode);
        load(modes[((i + d) % modes.length + modes.length) % modes.length]);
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
        const set = themeBin + "/theme-set";
        Quickshell.execDetached(mode === "theme" ? [set, it.key] : mode === "wall" ? [themeBin + "/wall-set", it.key] : [set, "--" + mode, it.key]);
    }
}
