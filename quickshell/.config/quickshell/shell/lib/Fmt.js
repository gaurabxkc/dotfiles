.pragma library

// Byte counts the way the waybar modules printed them: three significant
// figures, binary units, no space before the suffix.
function bytes(n) {
    const units = ["B", "K", "M", "G", "T"];
    let i = 0;
    while (n >= 1024 && i < units.length - 1) {
        n /= 1024;
        i++;
    }
    return (n >= 100 || i === 0 ? Math.round(n) : n.toFixed(1)) + units[i];
}

function percent(frac) {
    return Math.round(frac * 100) + "%";
}

// Pick from an icon ramp by fraction. Shared by battery, volume, brightness,
// wifi and temperature, all of which used waybar's format-icons the same way.
function ramp(icons, frac) {
    if (!icons || !icons.length)
        return "";
    const i = Math.round(frac * (icons.length - 1));
    return icons[Math.max(0, Math.min(icons.length - 1, i))];
}

// A month grid for the clock tooltip, as <tt> rich text.
//
// waybar rendered "<tt><small>{calendar}</small></tt>" and it is genuinely
// useful -- checking a date without opening anything. Today is bracketed
// rather than coloured so it survives whatever the palette is doing.
function calendar(date) {
    const y = date.getFullYear();
    const m = date.getMonth();
    const today = date.getDate();
    const first = new Date(y, m, 1);
    const days = new Date(y, m + 1, 0).getDate();

    // Monday-first, matching the locale this desktop uses elsewhere.
    let lead = (first.getDay() + 6) % 7;

    const rows = ["Mo Tu We Th Fr Sa Su"];
    let line = "   ".repeat(lead);
    for (let d = 1; d <= days; d++) {
        const cell = d === today ? (d < 10 ? "[" + d + "]" : "[" + d + "]") : (d < 10 ? " " + d + " " : " " + d + " ");
        line += d === today ? cell : cell;
        if ((lead + d) % 7 === 0) {
            rows.push(line.replace(/\s+$/, ""));
            line = "";
        }
    }
    if (line.trim())
        rows.push(line.replace(/\s+$/, ""));

    return rows.join("<br>").replace(/ /g, "&nbsp;");
}

// Seconds to a compact "2h 14m".
function duration(seconds) {
    if (!seconds || seconds <= 0)
        return "";
    const h = Math.floor(seconds / 3600);
    const m = Math.round((seconds % 3600) / 60);
    return h > 0 ? h + "h " + m + "m" : m + "m";
}

// waybar's pow_format(value, "B", binary=true) at its default spec:
// one decimal, then the binary prefix -- 112.4GiB.
function powBinary(bytes) {
    var units = ["", "k", "M", "G", "T", "P"];
    var f = bytes, p = 0;
    while (p + 1 < units.length && f / 1024 >= 1) {
        f /= 1024;
        p++;
    }
    return f.toFixed(1) + units[p] + (p ? "i" : "") + "B";
}

// ALabel::getIcon: index = value / (max / size), integer division both times.
function step(list, value, max) {
    var n = list.length;
    var idx = Math.floor(value / Math.floor((max || 100) / n));
    return list[Math.max(0, Math.min(n - 1, idx))];
}
