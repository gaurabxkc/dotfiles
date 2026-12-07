"""palette -- reading a theme's colours and the current state, without GTK.

Split out of carousel.py so a headless tool can use it. carousel.py imports
Gtk 4.0 at module scope, which is right for a picker and wrong for anything
that only wants to know what `ACCENT` is -- wall-gen renders PNGs with no
display attached and must not drag a toolkit in to look up six hex strings.

carousel.py re-exports every name here, so `carousel.read_palette(...)` and
`carousel.rgb(...)` still work and no picker changed.
"""

import os
import subprocess

HOME = os.path.expanduser("~")
THEME_DIR = os.path.join(HOME, ".config/theme")
PALETTE_DIR = os.path.join(THEME_DIR, "palettes")
STATE_FILE = os.path.join(THEME_DIR, "state")

# Every key any caller asks a palette for. Reading the union costs one sh
# invocation either way, and keeps callers from each maintaining a subset.
PALETTE_KEYS = (
    "NAME MODE BG0 BG1 BG2 BG3 FG0 FG1 FG2 FG3 ACCENT ACCENT2 "
    "RED ORANGE YELLOW GREEN CYAN BLUE MAGENTA BORDER_ACTIVE"
).split()


def read_profile(path, keys):
    """Source a shell profile with sh and echo the requested keys back.

    Palettes pack several assignments onto one line separated by ';', so a
    line-based parse would miss most values -- sourcing matches how theme-set
    consumes them.
    """
    if not path or not os.path.isfile(path):
        return {}
    script = '. "$1"; printf "%s\\n" ' + " ".join('"$' + k + '"' for k in keys)
    try:
        out = subprocess.run(
            ["sh", "-c", script, "sh", path],
            capture_output=True,
            text=True,
            timeout=5,
        ).stdout
    except (OSError, subprocess.SubprocessError):
        return {}
    values = out.split("\n")
    return {k: (values[i].strip() if i < len(values) else "") for i, k in enumerate(keys)}


def read_palette(slug):
    """The palette for a theme slug, as a dict of PALETTE_KEYS."""
    return read_profile(os.path.join(PALETTE_DIR, "%s.sh" % slug), PALETTE_KEYS)


def state_value(key):
    """One KEY= line out of ~/.config/theme/state, or None."""
    try:
        with open(STATE_FILE) as fh:
            for line in fh:
                if line.startswith(key + "="):
                    return line[len(key) + 1 :].strip()
    except OSError:
        pass
    return None


def rgb(hex6, fallback=(0.5, 0.5, 0.5)):
    """'cba6f7' -> (0.80, 0.65, 0.97), for Cairo's 0-1 components."""
    try:
        value = int(hex6, 16)
    except (TypeError, ValueError):
        return fallback
    return ((value >> 16 & 0xFF) / 255.0, (value >> 8 & 0xFF) / 255.0, (value & 0xFF) / 255.0)
