#!/usr/bin/env python3
"""prompt_contrast -- make prompt text colours readable on every prompt surface.

theme-set's gen_starship hands the palette to starship more or less verbatim,
and a theme's accents were picked for its own UI, not for text on its BG1-BG3
surfaces. Measured across the eighteen themes, tokyo's git branch dropped to
2.0:1 in rose-pine, runtimes and durations to ~2.5:1 in the light themes, and
the dim connector words (on / via / took / at) to 1.4-2.4:1 nearly everywhere.

For each colour this moves only its OKLab lightness, in the direction of the
theme's text colour (FG0), until its *worst* contrast against every given
surface reaches the target, and stops there. A colour that already passes comes
back byte-identical; one that fails keeps its hue and saturation, so a theme
still looks like itself. Moving toward FG0's side also pushes the colour away
from BG0, so crust-on-colour segments (`fg:crust bg:blue`) get more readable at
the same time, never less.

usage: prompt_contrast.py FG0 BG,BG,... NAME=HEX:TARGET ...
prints NAME=HEX per input, hex without '#'.
"""
import sys


def lum(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def contrast(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def _lin(x):
    return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4


def _gam(x):
    x = min(max(x, 0.0), 1.0)
    return 12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055


def to_oklab(h):
    r, g, b = (_lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def from_oklab(L, a, b):
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    rgb = (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
           -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
           -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
    return "".join(f"{round(_gam(c) * 255):02x}" for c in rgb)


def fix(colour, toward, bgs, target):
    """Move only OKLab lightness, toward FG0's side, until every bg passes.

    Hue and chroma are kept, so blue stays blue and green stays green; past the
    edge of sRGB the channels clip, which costs a little chroma at the extremes.
    """
    def worst(h):
        return min(contrast(h, bg) for bg in bgs)
    if worst(colour) >= target:
        return colour
    L, a, b = to_oklab(colour)
    up = lum(toward) > lum(colour)
    out = colour
    for step in range(1, 101):
        out = from_oklab(min(L + step * 0.005, 1) if up else max(L - step * 0.005, 0), a, b)
        if worst(out) >= target:
            return out
    return out


def main(argv):
    if len(argv) < 3:
        sys.exit(__doc__)
    toward = argv[0].lower()
    bgs = [b.lower() for b in argv[1].split(",") if b]
    for arg in argv[2:]:
        name, _, rest = arg.partition("=")
        colour, _, target = rest.partition(":")
        print(f"{name}={fix(colour.lower(), toward, bgs, float(target or 4.5))}")


if __name__ == "__main__":
    main(sys.argv[1:])
