// Parser for the theme engine's palette and state files.
//
// Both are shell fragments that theme-set sources, not a data format anyone
// designed for machine reading, so three quirks have to be handled:
//
//   BG0=191724; BG1=1f1d2e     several assignments on one line
//   NAME="Rose Pine"           optionally quoted values
//   ACCENT=c4a7e7              bare hex, no leading #
//
// Keeping the files exactly as theme-set writes them is deliberate: bash
// remains the only writer, and this reads what it already produces.

.pragma library

function parse(text) {
    const out = {};

    // An array may run over several lines -- cockpit's MODULES_RIGHT does --
    // so comments come off first and an open "=(" swallows lines until its
    // ")". Missing this dropped the whole right-hand side of the bar without
    // a word: the line simply failed to match and was skipped.
    const lines = [];
    let open = null;
    for (const rawLine of String(text).split("\n")) {
        // Strip comments. Anchored to start-or-whitespace so a '#' inside a
        // quoted value survives -- KVANTUM="__fallback__:KvSimplicityDark"
        // has none today, but a hex default would.
        const line = rawLine.replace(/(^|\s)#.*$/, "").trim();
        if (open !== null) {
            open += " " + line;
            if (line.indexOf(")") !== -1) {
                lines.push(open);
                open = null;
            }
        } else if (/^[A-Za-z_]\w*=\([^)]*$/.test(line)) {
            open = line;
        } else {
            lines.push(line);
        }
    }

    for (const line of lines) {
        if (!line)
            continue;
        // Bash arrays -- MODULES_LEFT=(group/storage custom/media) -- hold
        // spaces, so they must be matched before the line is split on ';'.
        //
        // Elements are unquoted after splitting. An element may HAVE to be
        // quoted: the slabs profile uses `|` as its divider token, and bare
        // `A=(a | b)` is a bash syntax error. Splitting first and stripping
        // after is safe because no element in any profile contains a space --
        // if one ever needs to, this has to become a real tokeniser.
        const arr = line.match(/^([A-Za-z_]\w*)=\(([^)]*)\)\s*$/);
        if (arr) {
            const body = arr[2].trim();
            out[arr[1]] = body ? body.split(/\s+/).map(unquote) : [];
            continue;
        }
        for (const part of line.split(";")) {
            const m = part.trim().match(/^([A-Za-z_]\w*)=(?:"([^"]*)"|'([^']*)'|(\S*))$/);
            if (m)
                out[m[1]] = m[2] !== undefined ? m[2] : m[3] !== undefined ? m[3] : m[4] || "";
        }
    }
    return out;
}

function unquote(s) {
    const m = String(s).match(/^"([^"]*)"$/) || String(s).match(/^'([^']*)'$/);
    return m ? m[1] : s;
}

// Palette values are bare 6-digit hex. Anything else (a name, an empty value
// from a palette that omits a key) passes through untouched so a missing key
// degrades to an invalid colour rather than "#undefined".
function hex(v) {
    return v && /^[0-9a-fA-F]{6}$/.test(v) ? "#" + v : v;
}
