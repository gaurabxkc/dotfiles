pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The keybind for each menu, read out of binds.lua.
//
// Parsed rather than hardcoded, and that is the whole point. A hint list that
// is maintained by hand drifts the moment a bind moves, and a hint that lies is
// worse than no hint -- it teaches the wrong key and you only find out by
// pressing it. This reads the same file Hyprland reads, so the menu cannot
// disagree with the keyboard.
//
// It parses the Lua rather than asking Hyprland because `hyprctl binds` reports
// Lua binds as opaque `__lua` handles with an arg index -- the dispatcher and
// its command are not visible from the outside at all.
Singleton {
    id: root

    // { "menu open wifi": "SUPER + ALT + N", ... }
    property var byCommand: ({})

    readonly property string path: Quickshell.env("HOME") + "/.config/hypr/modules/binds.lua"

    FileView {
        path: root.path
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: root.byCommand = root.parse(text())
    }

    // `hl.bind(mainMod .. " + ALT + N", ...)` -- the key is a Lua concatenation
    // of string literals and the mod variables declared at the top of the file.
    function resolveKey(expr, vars) {
        let out = "";
        for (const rawPart of expr.split("..")) {
            const part = rawPart.trim();
            const lit = part.match(/^"([^"]*)"$/);
            if (lit)
                out += lit[1];
            else if (vars[part] !== undefined)
                out += vars[part];
        }
        return out.replace(/\s+/g, " ").trim();
    }

    function parse(text) {
        const vars = {};
        let m;
        const varRe = /local\s+(mainMod|secondMod)\s*=\s*"([^"]*)"/g;
        while ((m = varRe.exec(text)) !== null)
            vars[m[1]] = m[2];

        // Most binds pass a local constant rather than a literal --
        // `hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd(launcher))` -- and
        // those are exactly the ones worth showing. Resolve the constants
        // first; for a pick() the quickshell side is the first string.
        const cmds = {};
        const pickRe = /local\s+(\w+)\s*=\s*pick\(\s*"([^"]*)"/g;
        while ((m = pickRe.exec(text)) !== null)
            cmds[m[1]] = m[2];
        const litRe = /local\s+(\w+)\s*=\s*"([^"]*)"\s*$/gm;
        while ((m = litRe.exec(text)) !== null)
            if (cmds[m[1]] === undefined)
                cmds[m[1]] = m[2];

        const out = {};
        const bindRe = /hl\.bind\(\s*([^,]+?),\s*hl\.dsp\.exec_cmd\(\s*([\s\S]{0,120}?)[\),]/g;
        while ((m = bindRe.exec(text)) !== null) {
            const key = root.resolveKey(m[1], vars);
            const arg = m[2].trim();

            let cmd = null;
            const pick = arg.match(/^pick\(\s*"([^"]*)"/);
            const lit = arg.match(/^"([^"]*)"/);
            if (pick)
                cmd = pick[1];
            else if (lit)
                cmd = lit[1];
            else {
                const id = arg.match(/^(\w+)/);
                if (id && cmds[id[1]] !== undefined)
                    cmd = cmds[id[1]];
            }

            if (!key || !cmd)
                continue;

            // Stored under the ipc verb -- "menu open wifi", "launcher drun" --
            // so a caller asks by what it does, not how it is spelled.
            const ipc = cmd.match(/ipc\s+call\s+(.+?)\s*$/);
            const store = ipc ? ipc[1] : cmd;
            if (out[store] === undefined)
                out[store] = key;
        }
        return out;
    }

    function forCommand(cmd) {
        return root.byCommand[cmd] || "";
    }
}
