pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import "root:/Config"
import "../lib/Icons.js" as Icons

// What the picker is currently showing.
//
// Every rofi caller in the setup becomes a mode here: drun, run, the clipboard
// history, the power menu, the six theme pickers and the desk-* menus. They are
// all the same list UI over a different item array, which is the entire reason
// rofi could be one binary serving fifteen scripts -- and the reason this can be
// one component serving fifteen modes.
//
// The theme pickers deliberately do NOT write ~/.config/theme/state. They call
// theme-set, which writes it atomically, regenerates the fifteen apps that still
// need generating, and calls back over ipc. theme-set stays the only writer;
// a second one would race its atomic_write.
Singleton {
    id: root

    property bool open: false
    property string mode: ""
    property string placeholder: "Search"
    property var items: []

    // Menu stack, so a submenu can return to its parent. desk/bin/lib/menu.sh
    // did this with recursive shell invocations.
    property var stack: []

    // A real binding, not an imperative read inside drun(). Quickshell's
    // singletons connect on first BINDING -- read imperatively, DesktopEntries
    // returns an empty list and never scans. Same trap as Networking.
    readonly property var applications: DesktopEntries.applications.values

    readonly property string themeBin: Quickshell.env("HOME") + "/.config/theme/bin"
    readonly property string hyprScripts: Quickshell.env("HOME") + "/.config/hypr/scripts"

    Process {
        id: runner
    }

    function exec(cmd) {
        runner.running = false;
        runner.command = ["sh", "-c", cmd];
        runner.running = true;
    }

    function show(mode, placeholder, items) {
        root.mode = mode;
        root.placeholder = placeholder;
        root.items = items;
        root.open = true;
    }

    function push(mode, placeholder, items) {
        root.stack = root.stack.concat([{ mode: root.mode, placeholder: root.placeholder, items: root.items }]);
        show(mode, placeholder, items);
    }

    function pop() {
        if (!root.stack.length) {
            root.open = false;
            return;
        }
        const prev = root.stack[root.stack.length - 1];
        root.stack = root.stack.slice(0, -1);
        show(prev.mode, prev.placeholder, prev.items);
    }

    function close() {
        root.open = false;
        root.stack = [];
    }

    // ---- drun ------------------------------------------------------------

    function drun() {
        const out = [];
        for (const app of root.applications) {
            if (app.noDisplay)
                continue;
            out.push({
                // DesktopEntry.icon is an icon NAME, not a path. iconPath
                // resolves it against the current icon theme; the second
                // argument lets it fall back rather than returning nothing.
                icon: app.icon ? Quickshell.iconPath(app.icon, true) : "",
                label: app.name,
                sublabel: app.genericName || app.comment || "",
                action: () => app.execute()
            });
        }
        out.sort((a, b) => a.label.localeCompare(b.label));
        root.stack = [];
        show("drun", "Applications", out);
    }

    // ---- run -------------------------------------------------------------
    //
    // A bare exec. The picker matches against nothing, so the typed text is
    // what runs -- which is what `rofi -show run` did.

    function run() {
        root.stack = [];
        show("run", "Run a command", []);
    }

    function runLiteral(text) {
        if (text)
            exec(text);
        close();
    }

    // ---- clipboard -------------------------------------------------------
    //
    // cliphist keeps storing exactly as it does now -- the two wl-paste
    // watchers in autostart are untouched. Only the picker moves.

    Process {
        id: clipList
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    if (!line.trim())
                        continue;
                    const tab = line.indexOf("\t");
                    const id = tab === -1 ? line : line.substring(0, tab);
                    const preview = tab === -1 ? line : line.substring(tab + 1);
                    out.push({
                        glyph: Icons.disk,
                        label: preview,
                        action: () => root.exec("cliphist decode " + id + " | wl-copy")
                    });
                }
                root.stack = [];
                root.show("clip", "Clipboard", out);
            }
        }
    }

    function clip() {
        clipList.running = false;
        clipList.running = true;
    }

    // ---- power -----------------------------------------------------------
    //
    // Same five entries powermenu.sh had. Lock goes through logind rather than
    // calling the locker directly, so hypridle's on_lock hooks still fire --
    // that routing was a deliberate fix and is preserved here.

    function power() {
        root.stack = [];
        show("power", "Power", [
            { glyph: Icons.powerLock, label: "Lock", sublabel: "loginctl lock-session", action: () => exec("loginctl lock-session") },
            { glyph: Icons.powerSuspend, label: "Suspend", sublabel: "systemctl suspend", action: () => exec("systemctl suspend") },
            { glyph: Icons.powerLogout, label: "Log out", sublabel: "end the Hyprland session", action: () => exec("hyprctl dispatch exit") },
            { glyph: Icons.powerReboot, label: "Reboot", sublabel: "systemctl reboot", action: () => exec("systemctl reboot") },
            { glyph: Icons.powerOff, label: "Shut down", sublabel: "systemctl poweroff", action: () => exec("systemctl poweroff") }
        ]);
    }

    // ---- theme axes ------------------------------------------------------

    function axisItems(axis, flag, current) {
        const out = [];
        for (const name of axis) {
            out.push({
                glyph: name === current ? Icons.wsActive : Icons.wsEmpty,
                label: name,
                sublabel: name === current ? "current" : "",
                action: () => exec(root.themeBin + "/theme-set " + (flag ? flag + " " : "") + name)
            });
        }
        return out;
    }

    function themes() {
        root.stack = [];
        show("theme", "Palette", axisItems(["catppuccin", "dracula", "everforest", "gruvbox-material", "kanagawa", "nord", "rose-pine", "tokyo-night"], "", Theme.state.THEME));
    }

    function bars() {
        root.stack = [];
        show("bar", "Bar profile", axisItems(["capsules", "minimal", "solid"], "--bar", Theme.state.BAR));
    }

    function launchers() {
        root.stack = [];
        show("launcher", "Launcher layout", axisItems(["spotlight", "grid", "squared"], "--launcher", Theme.state.LAUNCHER));
    }

    function panels() {
        root.stack = [];
        show("panel", "Panel profile", axisItems(["full", "essentials", "minimal"], "--panel", Theme.state.PANEL));
    }

    function prompts() {
        root.stack = [];
        show("prompt", "Prompt", axisItems(["tokyo", "minimal", "powerline", "pure", "lambda", "arrow", "bracket", "classic", "compact", "dev", "full", "git"], "--prompt", Theme.state.PROMPT));
    }

    function fonts() {
        root.stack = [];
        show("font", "Font", axisItems(["iosevka", "jetbrains", "maple"], "--font", Theme.state.FONT));
    }

    // ---- desk menus ------------------------------------------------------

    function desk() {
        root.stack = [];
        show("desk", "Desk", [
            { glyph: Icons.wifi[4], label: "Network", action: () => push("desk-wifi", "Wi-Fi", wifiItems()) },
            { glyph: Icons.bluetooth, label: "Bluetooth", action: () => push("desk-bt", "Bluetooth", btItems()) },
            { glyph: Icons.volume[2], label: "Audio", action: () => exec("pavucontrol") },
            { glyph: Icons.brightness[2], label: "Displays", action: () => exec("nwg-displays") },
            { glyph: Icons.cpu, label: "Power profile", action: () => push("desk-power", "Power profile", powerProfileItems()) },
            { glyph: Icons.clock, label: "Font", action: () => fonts() },
            { glyph: Icons.power, label: "Session", action: () => power() }
        ]);
    }

    // Deep links. SUPER+ALT+{N,B,A,D} jumped straight into a desk-menu subtree
    // and must still land in the same place, not at the root.
    function wifi() {
        root.stack = [];
        show("desk-wifi", "Wi-Fi", wifiItems());
    }

    function bluetooth() {
        root.stack = [];
        show("desk-bt", "Bluetooth", btItems());
    }

    function audio() {
        exec("pavucontrol");
    }

    function displays() {
        exec("nwg-displays");
    }

    function wifiItems() {
        const out = [];
        for (const d of Networking.devices.values) {
            if (d.networks === undefined)
                continue;
            for (const n of d.networks.values) {
                out.push({
                    glyph: n.connected ? Icons.wifi[4] : Icons.wifi[1],
                    label: n.name,
                    sublabel: (n.connected ? "connected" : n.known ? "known" : "") + "  " + Math.round(n.signalStrength * 100) + "%",
                    action: () => {
                        if (!n.connected)
                            n.connect();
                    }
                });
            }
        }
        return out;
    }

    function btItems() {
        const out = [];
        for (const d of Bluetooth.devices.values) {
            out.push({
                glyph: d.connected ? Icons.bluetoothConnected : Icons.bluetooth,
                label: d.name || d.address,
                sublabel: d.connected ? "connected" : d.paired ? "paired" : "",
                action: () => d.connected = !d.connected
            });
        }
        return out;
    }

    function powerProfileItems() {
        const out = [];
        for (const p of ["performance", "balanced", "power-saver"]) {
            out.push({
                glyph: Icons.cpu,
                label: p,
                action: () => exec("powerprofilesctl set " + p)
            });
        }
        return out;
    }

    // ---- wallpaper -------------------------------------------------------
    //
    // wall-set stays: it records state, syncs the lock screen wallpaper and
    // drives awww. Only the picking moves here, which is the part that existed
    // solely because rofi cannot show an image.

    Process {
        id: wallList
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const path = line.trim();
                    if (!path)
                        continue;
                    out.push({
                        icon: "file://" + path,
                        label: path.split("/").pop(),
                        action: () => root.exec(root.themeBin + "/wall-set " + JSON.stringify(path))
                    });
                }
                root.stack = [];
                root.show("wallpaper", "Wallpaper", out);
            }
        }
    }

    function wallpapers() {
        wallList.running = false;
        wallList.command = ["sh", "-c", "find ~/Pictures/Wallpapers -type f \\( -name '*.png' -o -name '*.jpg' -o -name '*.jpeg' \\) | sort"];
        wallList.running = true;
    }
}
