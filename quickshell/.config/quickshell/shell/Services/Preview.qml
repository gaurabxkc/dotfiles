pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "root:/Config"

// The preview pickers: palette, wallpaper, bar profile.
//
// Kept apart from Services/Launcher on purpose. A launcher is a list you filter
// by typing; these are galleries you move through by looking. Sharing one
// controller between them is how the wallpaper picker ended up as a list of
// filenames -- which threw away the only thing that made it usable.
//
// Selection applies through theme-set and wall-set exactly as the shell pickers
// did, so those stay the single writer of ~/.config/theme/state.
Singleton {
    id: root

    property bool open: false
    property string mode: ""
    property string title: ""
    property var items: []
    property int index: 0

    readonly property string themeBin: Quickshell.env("HOME") + "/.config/theme/bin"
    readonly property var currentItem: index >= 0 && index < items.length ? items[index] : null

    // A real binding, which does two jobs. It instantiates Palettes -- a
    // Quickshell singleton does not exist until something binds to it, so
    // reading Palettes.names imperatively inside themes() kicks off the load
    // and then returns the empty list it had a microsecond earlier. And it
    // makes the gallery correct when the read finishes AFTER it was opened.
    readonly property var paletteNames: Palettes.names

    onPaletteNamesChanged: if (root.mode === "theme")
        rebuildThemes()

    Process {
        id: runner
    }

    function exec(cmd) {
        runner.running = false;
        runner.command = ["sh", "-c", cmd];
        runner.running = true;
    }

    function close() {
        root.open = false;
    }

    // ---- palettes ---------------------------------------------------------

    function rebuildThemes() {
        const active = Theme.state.THEME || "nord";
        const out = [];
        for (const slug of root.paletteNames) {
            out.push({
                slug: slug,
                label: Palettes.displayName(slug),
                active: slug === active
            });
        }
        root.items = out;
        root.index = Math.max(0, out.findIndex(i => i.active));
    }

    function themes() {
        root.mode = "theme";
        root.title = "Palette";
        rebuildThemes();
        root.open = true;
    }

    // ---- wallpapers -------------------------------------------------------
    //
    // The active theme's folder, as wall-pick browses it: switching the image
    // should never disturb the palette.

    Process {
        id: wallList

        stdout: StdioCollector {
            onStreamFinished: {
                const active = Theme.wallpaper;
                const out = [];
                for (const line of text.split("\n")) {
                    const path = line.trim();
                    if (!path)
                        continue;
                    out.push({
                        path: path,
                        label: path.split("/").pop(),
                        active: path === active
                    });
                }

                root.items = out;
                root.mode = "wallpaper";
                root.title = "Wallpaper";
                root.index = Math.max(0, out.findIndex(i => i.active));
                root.open = out.length > 0;
            }
        }
    }

    function wallpapers() {
        const theme = Theme.state.THEME || "nord";
        wallList.running = false;
        wallList.command = ["sh", "-c", `find "$HOME/Pictures/Wallpapers/${theme}" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | sort`];
        wallList.running = true;
    }

    // ---- apply ------------------------------------------------------------

    function accept(i) {
        const item = root.items[i];
        root.open = false;
        if (!item)
            return;

        if (root.mode === "theme")
            exec(`${root.themeBin}/theme-set ${item.slug}`);
        else if (root.mode === "wallpaper")
            exec(`${root.themeBin}/wall-set ${JSON.stringify(item.path)}`);
    }
}
