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
