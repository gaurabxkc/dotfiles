pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/ShVars.js" as Sh

// Every palette, not just the active one.
//
// Theme.qml loads the palette in use; this loads all eight, because a theme
// picker that shows a preview has to draw each option in its OWN colours. That
// is the whole point of the carousel theme-pick already renders -- you choose a
// palette by looking at it, not by reading its name.
Singleton {
    id: root

    // { slug: { NAME, BG0, ..., ACCENT, ... } }
    property var all: ({})
    property var names: []

    readonly property bool loaded: names.length > 0

    Process {
        id: reader
        running: true
        command: ["sh", "-c", "for f in \"$HOME\"/.config/theme/palettes/*.sh; do echo \"@@@ $(basename \"$f\" .sh)\"; cat \"$f\"; done"]

        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                const order = [];
                let current = null;
                let buffer = [];

                const flush = () => {
                    if (!current)
                        return;
                    const vars = Sh.parse(buffer.join("\n"));
                    if (vars.BG0) {
                        out[current] = vars;
                        order.push(current);
                    }
                };

                for (const line of text.split("\n")) {
                    if (line.indexOf("@@@ ") === 0) {
                        flush();
                        current = line.substring(4).trim();
                        buffer = [];
                    } else {
                        buffer.push(line);
                    }
                }
                flush();

                root.all = out;
                root.names = order;
            }
        }
    }

    function get(slug, key) {
        const p = root.all[slug];
        return p ? Sh.hex(p[key]) : "#000000";
    }

    function displayName(slug) {
        const p = root.all[slug];
        return p && p.NAME ? p.NAME : slug;
    }

    function reload() {
        reader.running = false;
        reader.running = true;
    }
}
