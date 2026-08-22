.pragma library

// Subsequence fuzzy matching.
//
// There is no built-in matcher in Quickshell, and rofi's was the thing being
// replaced, so this has to be good enough not to be noticed.
//
// Score = consecutive-run bonus + word-boundary bonus - length penalty, with
// exact / prefix / word-start shortcuts above it so typing the first letters of
// a name ranks it first. Ties break on frecency, which the caller supplies.

function score(needle, haystack) {
    if (!needle)
        return 0;
    const n = needle.toLowerCase();
    const h = String(haystack).toLowerCase();

    if (h === n)
        return 1000;
    if (h.indexOf(n) === 0)
        return 800 - h.length;
    if (h.indexOf(" " + n) !== -1)
        return 600 - h.length;
    if (h.indexOf(n) !== -1)
        return 400 - h.length;

    // Subsequence walk: every character of the needle must appear in order.
    let hi = 0;
    let points = 0;
    let run = 0;
    for (let ni = 0; ni < n.length; ni++) {
        const c = n[ni];
        let found = -1;
        while (hi < h.length) {
            if (h[hi] === c) {
                found = hi;
                break;
            }
            hi++;
        }
        if (found === -1)
            return -1;

        const prev = found > 0 ? h[found - 1] : " ";
        const boundary = prev === " " || prev === "-" || prev === "_" || prev === ".";
        run = (ni > 0 && found === hi) ? run + 1 : 0;
        points += 10 + run * 5 + (boundary ? 8 : 0);
        hi = found + 1;
    }
    return points - h.length * 0.1;
}

// Rank a list of {label, sublabel} against a query. Items keep their identity;
// only the order changes.
function rank(items, query, frecency) {
    if (!query)
        return items.slice();

    const scored = [];
    for (const item of items) {
        let s = score(query, item.label || "");
        const sub = item.sublabel ? score(query, item.sublabel) * 0.5 : -1;
        if (sub > s)
            s = sub;
        if (s > 0) {
            const bonus = frecency && frecency[item.label] ? frecency[item.label] * 2 : 0;
            scored.push({ item: item, s: s + bonus });
        }
    }
    scored.sort((a, b) => b.s - a.s);

    const out = [];
    for (const x of scored)
        out.push(x.item);
    return out;
}
