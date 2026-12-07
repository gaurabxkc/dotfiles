pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "root:/Config"

// The picker's state: what is listed, what is typed, what is highlighted,
// and where the answer goes.
//
// For `rofi -dmenu` callers (qs-dmenu), the rows come from a file the
// wrapper wrote and the answer goes back through a FIFO it is waiting on:
// "ok\n<line>" or "cancel". Exit codes and output match rofi's, so a script
// switches from rofi to this by changing one word.
Singleton {
    id: root

    property bool open: false
    // Emitted on every open, so the window clears its field even when the
    // query was already empty and no change signal would fire.
    signal opened
    // dmenu | drun | run | clip
    property string mode: "dmenu"
    property string query: ""
    property int current: 0

    // dmenu options, as rofi took them.
    property bool password: false
    property bool noCustom: false
    property bool listless: false      // -lines 0
    property bool indexOut: false      // -format i
    property int displayColumn: 0      // -display-columns N (1-based), 0 = whole line
    property string reply: ""          // the FIFO

    // Each row: { line, text, hint, icon, index }.
    property var rows: []

    // What is listed for the current query.
    //
    // dmenu keeps rofi's "normal" matching with -i: every word typed must
    // appear somewhere in the row, in any case, in input order. Apps and
    // commands are ranked: name prefix first, then a word starting with the
    // query, then anywhere -- and within each, the most used first.
    readonly property var shown: {
        const q = query.trim().toLowerCase();
        const words = q.split(/\s+/).filter(w => w);
        if (listless)
            return [];
        let out;
        if (mode === "drun" || mode === "run") {
            const pool = mode === "drun" ? apps : commands;
            if (!words.length) {
                out = pool;
            } else {
                const scored = [];
                for (const r of pool) {
                    const name = r.text.toLowerCase();
                    const hay = (name + " " + (r.hint || "") + " " + (r.keys || "")).toLowerCase();
                    if (!words.every(w => hay.indexOf(w) !== -1))
                        continue;
                    const tier = name.startsWith(q) ? 0 : (" " + name).indexOf(" " + words[0]) !== -1 ? 1 : 2;
                    scored.push({ r: r, tier: tier });
                }
                scored.sort((a, b) => a.tier - b.tier || (b.r.uses || 0) - (a.r.uses || 0));
                out = scored.map(x => x.r);
            }
            if (mode === "drun" && Extras.launcherCalculator) {
                const c = calc(query);
                if (c !== null)
                    out = [{ text: c, hint: "Enter copies", glyph: "\u{F00EC}", calc: true }].concat(out);
            }
            return out;
        }
        if (!words.length)
            return rows;
        return rows.filter(r => {
            const hay = (r.text + " " + (r.hint || "")).toLowerCase();
            return words.every(w => hay.indexOf(w) !== -1);
        });
    }

    // A sum: digits, operators and brackets only, with at least one
    // operator. Evaluated as JavaScript arithmetic after that check, so
    // nothing but arithmetic can run.
    function calc(t) {
        const e = String(t).trim().replace(/\s+/g, "").replace(/\^/g, "**").replace(/,/g, "");
        if (!/^[\d.+\-*/%()]+$/.test(e) || !/\d[+\-*/%^]|\*\*/.test(e))
            return null;
        try {
            const v = Function("return (" + e + ")")();
            if (typeof v !== "number" || !isFinite(v))
                return null;
            return "= " + String(Math.round(v * 1e10) / 1e10);
        } catch (err) {
            return null;
        }
    }

    onQueryChanged: current = 0

    // Desk menu rows put their keybind after a run of spaces, padded out to a
    // column for rofi's fixed layout. The picker right-aligns it instead.
    function splitHint(t) {
        const m = t.match(/^(.*?\S)\s{3,}(\S.*)$/);
        return m ? [m[1], m[2]] : [t, ""];
    }

    function parseLine(raw, i) {
        let line = raw, icon = "";
        const nul = raw.indexOf("\u0000");
        if (nul !== -1) {
            line = raw.slice(0, nul);
            const opts = raw.slice(nul + 1).split("\u001f");
            for (let k = 0; k + 1 < opts.length; k += 2)
                if (opts[k] === "icon")
                    icon = opts[k + 1];
        }
        let label = line;
        if (displayColumn > 0) {
            const cols = line.split("\t");
            label = cols.slice(displayColumn - 1).join("\t");
        }
        const parts = splitHint(label);
        // Desk and power menu rows lead with a Nerd Font glyph; it moves into
        // the icon column so every row's label starts at the same x.
        let glyph = "", text = parts[0];
        const g = text.match(/^\s*((?:[\uE000-\uF8FF]|[\uDB80-\uDBFF][\uDC00-\uDFFF]))\s+(.*)$/);
        if (g && !icon) {
            glyph = g[1];
            text = g[2];
        }
        return { line: line, text: text, hint: parts[1], icon: icon, glyph: glyph, index: i };
    }

    // --- dmenu -----------------------------------------------------------

    // The rows arrive in a file qs-dmenu wrote. Read with cat rather than a
    // FileView: re-pointing a FileView and reading it at once returned the
    // previous file's text, or none.
    property var pendingFlags: []

    Process {
        id: input
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text === "" ? [] : text.replace(/\n$/, "").split("\n");
                root.rows = lines.map((l, i) => root.parseLine(l, i));
                root.mode = root.pendingFlags.indexOf("clip") !== -1 ? "clip" : "dmenu";
                root.query = "";
                root.current = 0;
                root.open = true;
                root.opened();
            }
        }
    }

    function dmenu(file, fifo, flags) {
        if (root.open)
            root.finish(false, "");
        const f = String(flags).split(/\s+/);
        root.password = f.indexOf("password") !== -1;
        root.noCustom = f.indexOf("no-custom") !== -1;
        root.listless = f.indexOf("lines0") !== -1 || root.password;
        root.indexOut = f.indexOf("format-i") !== -1;
        const dc = f.find(x => x.startsWith("cols"));
        root.displayColumn = dc ? parseInt(dc.slice(4), 10) || 0 : 0;
        root.reply = fifo;
        root.pendingFlags = f;
        input.command = ["cat", file];
        input.running = true;
    }

    Process {
        id: writer
    }

    function finish(ok, out) {
        if (root.reply) {
            writer.command = ["sh", "-c", "printf '%s\\n%s\\n' \"$1\" \"$2\" > \"$3\"", "x", ok ? "ok" : "cancel", out, root.reply];
            writer.running = true;
        }
        root.reply = "";
        root.open = false;
    }

    // Apps get their own systemd scope. Spawned plainly they land in
    // quickshell.service's cgroup, and every shell restart (Restart=always,
    // or a service restart after a Touch/ edit) kills them with it -- that is
    // how stremio-service's tray icon kept vanishing.
    function scoped(argv) {
        return ["systemd-run", "--user", "--scope", "--quiet", "--collect", "--slice=app.slice", "--"].concat(argv);
    }

    function launch(entry) {
        if (entry.runInTerminal || !entry.command || entry.command.length === 0) {
            entry.execute();
            return;
        }
        Quickshell.execDetached({
            command: scoped(entry.command),
            workingDirectory: entry.workingDirectory || Quickshell.env("HOME")
        });
    }

    function accept() {
        const r = shown[current];
        if (mode === "drun") {
            if (!r)
                return;
            if (r.calc) {
                Quickshell.execDetached(["wl-copy", r.text.replace(/^= /, "")]);
            } else {
                bump("apps", r.id);
                launch(r.entry);
            }
            open = false;
            return;
        }
        if (mode === "run") {
            const cmd = r ? r.text : query.trim();
            if (cmd) {
                bump("commands", cmd);
                Quickshell.execDetached(scoped(["sh", "-c", cmd]));
            }
            open = false;
            return;
        }
        if (mode === "dmenu" || mode === "clip") {
            if (r && !password)
                finish(true, indexOut ? String(r.index) : r.line);
            else if (!noCustom || password)
                finish(true, query);
            return;
        }
    }

    function cancel() {
        if (mode === "dmenu" || mode === "clip")
            finish(false, "");
        else
            open = false;
    }

    function move(d) {
        const n = shown.length;
        if (n)
            current = (current + d + n) % n;
    }

    // --- apps and commands -----------------------------------------------

    // Use counts, by desktop id and by command line. Seeded once from rofi's
    // own caches, so the order you had in rofi is the order you start with.
    property var uses: ({ apps: {}, commands: {} })
    readonly property string store: Quickshell.env("HOME") + "/.local/state/quickshell/launcher.json"

    FileView {
        id: storeFile
        path: root.store
        printErrors: false
        onLoaded: {
            try {
                const u = JSON.parse(text());
                root.uses = { apps: u.apps || {}, commands: u.commands || {} };
            } catch (e) {}
        }
        onLoadFailed: seed.running = true
    }

    Process {
        id: seed
        command: ["sh", "-c", "cat ~/.cache/rofi3.druncache 2>/dev/null; printf '\\n--RUN--\\n'; tr '\\0' '\\n' < ~/.cache/rofi-4.runcache 2>/dev/null | awk 'NF>1 && $1 ~ /^[0-9]+$/'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const u = { apps: {}, commands: {} };
                let part = "apps";
                for (const line of text.split("\n")) {
                    if (line === "--RUN--") {
                        part = "commands";
                        continue;
                    }
                    const m = line.match(/^(\d+) (.+)$/);
                    // rofi's runcache line is "count display\x1fcommand";
                    // keep only the display part or the separator shows up
                    // in the run list.
                    if (m)
                        u[part][part === "apps" ? m[2].replace(/\.desktop$/, "") : m[2].split("\u001f")[0]] = parseInt(m[1], 10);
                }
                root.uses = u;
                root.save();
            }
        }
    }

    Process {
        id: saver
    }

    function save() {
        saver.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "x", root.store, JSON.stringify(root.uses)];
        saver.running = true;
    }

    function bump(kind, key) {
        const u = { apps: Object.assign({}, uses.apps), commands: Object.assign({}, uses.commands) };
        u[kind][key] = (u[kind][key] || 0) + 1;
        uses = u;
        save();
    }

    readonly property var apps: {
        const list = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay)
                continue;
            const id = String(e.id).replace(/\.desktop$/, "");
            list.push({
                id: id,
                entry: e,
                text: e.name,
                hint: e.genericName || "",
                keys: (e.keywords || []).join(" ") + " " + (e.comment || ""),
                icon: e.icon,
                uses: root.uses.apps[id] || 0
            });
        }
        list.sort((a, b) => b.uses - a.uses || a.text.localeCompare(b.text));
        return list;
    }

    // Every command on PATH, read when the run prompt opens.
    property var commands: []

    Process {
        id: pathScan
        command: ["sh", "-c", "IFS=:; for d in $PATH; do [ -d \"$d\" ] && ls -1 \"$d\"; done 2>/dev/null | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = text.split("\n").filter(n => n);
                const hist = Object.keys(root.uses.commands);
                const all = hist.concat(names.filter(n => hist.indexOf(n) === -1));
                root.commands = all.map(n => ({ text: n, uses: root.uses.commands[n] || 0 })).sort((a, b) => b.uses - a.uses);
            }
        }
    }

    function show(m) {
        if (root.open && root.mode === m) {
            cancel();
            return;
        }
        if (root.open)
            cancel();
        root.mode = m;
        root.password = false;
        root.noCustom = false;
        root.listless = false;
        root.query = "";
        root.current = 0;
        if (m === "run")
            pathScan.running = true;
        root.open = true;
        root.opened();
    }
}
