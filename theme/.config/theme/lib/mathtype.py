"""mathtype -- a small LaTeX-subset math typesetter drawing onto Cairo.

There is no TeX on this machine, and the wallpapers need real math: limits over
a summation sign, fraction bars, radicals that grow to fit what is under them.
So this is a miniature of the real thing -- parser, box model, renderer -- cut
down to exactly what bin/wall-gen's catalogue asks for.

The typeface is CMU Serif (Computer Modern Unicode), which is what the original
hand-made wallpaper used, so generated art sits beside it without a seam.

    Box      w / a / d -- advance width, ascent and descent from the baseline,
             plus draw(ctx, x, y) where y IS the baseline. Every box is
             positioned by its baseline, the way TeX does it, which is what
             makes a fraction inside a radical inside a superscript line up.

Metrics come from *ink* extents rather than logical ones: a font's logical
ascent covers the whole line box, so a superscript placed against it floats far
too high. Widths stay logical, because that is the advance.

Sizing is measured, never guessed. `render()` lays the expression out at a
nominal size onto a RecordingSurface, asks it for the true ink bounds, and only
then picks the scale and offset that put those bounds where the caller wants
them. Hinting is off throughout, so that measurement stays exact under the
final scale instead of drifting by a pixel per glyph.
"""

import math

import gi

gi.require_version("Pango", "1.0")
gi.require_version("PangoCairo", "1.0")

import cairo  # noqa: E402
from gi.repository import Pango, PangoCairo  # noqa: E402

FAMILY = "CMU Serif"
DEVANAGARI = "NewComputerModern 10 Devanagari"

# Style levels, as TeX has them: a superscript is set in script size, a
# superscript of a superscript in scriptscript, and it stops there.
SCRIPT = 0.70
SCRIPTSCRIPT = 0.55

# Proportions below are all in ems of the box's own size, so a fraction nested
# in a superscript keeps the same look at 70% the size.
AXIS = 0.25  # height of the math axis -- where a fraction bar sits
RULE = 0.045  # fraction bar / vinculum thickness
FRAC_GAP = 0.13  # clearance between bar and numerator or denominator
FRAC_PAD = 0.12  # side bearing either side of a fraction
SUP_MIN = 0.42  # smallest superscript rise
SUP_DROP = 0.18  # how far a superscript sits below the top of a tall base
SUB_MIN = 0.20
SUB_GAP = 0.10
THIN = 0.18  # \, and the space around a binary operator
MED = 0.28  # the space around a relation
LIMIT_GAP = 0.12  # between a big operator and its limit

RELATIONS = set("=<>") | {"≈", "≤", "≥", "→", "∈", "≡", "≠"}
BINARIES = {"+", "−", "±", "∓", "×", "·"}

# \command -> (glyph, upright?, size multiple). Lowercase Greek is italic
# because TeX takes it from the math italic font; capitals are upright.
SYMBOLS = {
    "alpha": ("α", False, 1.0), "beta": ("β", False, 1.0),
    "gamma": ("γ", False, 1.0), "delta": ("δ", False, 1.0),
    "epsilon": ("ε", False, 1.0), "zeta": ("ζ", False, 1.0),
    "eta": ("η", False, 1.0), "theta": ("θ", False, 1.0),
    "kappa": ("κ", False, 1.0), "lambda": ("λ", False, 1.0),
    "mu": ("μ", False, 1.0), "nu": ("ν", False, 1.0),
    "xi": ("ξ", False, 1.0), "pi": ("π", False, 1.0),
    "rho": ("ρ", False, 1.0), "sigma": ("σ", False, 1.0),
    "tau": ("τ", False, 1.0), "phi": ("φ", False, 1.0),
    "varphi": ("ϕ", False, 1.0), "chi": ("χ", False, 1.0),
    "psi": ("ψ", False, 1.0), "omega": ("ω", False, 1.0),
    "Gamma": ("Γ", True, 1.0), "Delta": ("Δ", True, 1.0),
    "Theta": ("Θ", True, 1.0), "Lambda": ("Λ", True, 1.0),
    "Xi": ("Ξ", True, 1.0), "Pi": ("Π", True, 1.0),
    "Sigma": ("Σ", True, 1.0), "Phi": ("Φ", True, 1.0),
    "Psi": ("Ψ", True, 1.0), "Omega": ("Ω", True, 1.0),
    "infty": ("∞", True, 1.0), "partial": ("∂", False, 1.0),
    "nabla": ("∇", True, 1.0), "cdot": ("·", True, 1.0),
    "times": ("×", True, 1.0), "pm": ("±", True, 1.0),
    "approx": ("≈", True, 1.0), "leq": ("≤", True, 1.0),
    "geq": ("≥", True, 1.0), "neq": ("≠", True, 1.0),
    "to": ("→", True, 1.0), "in": ("∈", True, 1.0),
    "cdots": ("⋯", True, 1.0), "ldots": ("…", True, 1.0),
    "dots": ("⋯", True, 1.0), "prime": ("′", True, 1.0),
    "degree": ("°", True, 1.0),
    # Large operators. \sum sets its limits above and below; \int and \oint
    # take them at the side, which is what LaTeX does in display style too.
    "sum": ("∑", True, 1.75),
    "prod": ("∏", True, 1.75),
    "int": ("∫", True, 1.95),
    "oint": ("∮", True, 1.95),
}
LIMITS_ABOVE = {"sum", "prod"}

SPACES = {",": THIN, ";": MED, "quad": 1.0, "!": -THIN}

# \log-like operators: set upright, and preceded by a thin space so `a\cosh x`
# does not come out as the single word "acosh".
FUNCTIONS = {
    "sin", "cos", "tan", "cot", "sec", "csc", "sinh", "cosh", "tanh",
    "log", "ln", "exp", "lim", "max", "min", "det", "arg",
}


def font_options():
    """Unhinted, so metrics stay linear under the final scale.

    render() measures at a nominal size and draws under a scaled CTM. With
    hinting on, every glyph would snap to the pixel grid twice -- once while
    measuring and once while drawing, at different sizes -- and the ink box the
    measurement promised would not be the ink box that landed.
    """
    opts = cairo.FontOptions()
    opts.set_hint_style(cairo.HINT_STYLE_NONE)
    opts.set_hint_metrics(cairo.HINT_METRICS_OFF)
    opts.set_antialias(cairo.ANTIALIAS_GRAY)
    return opts


# --------------------------------------------------------------------- boxes --
class Box:
    """w = advance width, a = ascent above baseline, d = descent below it."""

    w = a = d = 0.0

    def draw(self, ctx, x, y):
        raise NotImplementedError

    @property
    def h(self):
        return self.a + self.d


class Kern(Box):
    def __init__(self, w):
        self.w = w

    def draw(self, ctx, x, y):
        pass


class Run(Box):
    """One shaped text run. The atom everything else is built out of."""

    def __init__(self, ctx, text, size, italic=False, color=(1, 1, 1), family=FAMILY):
        self.text, self.color = text, color
        self.layout = PangoCairo.create_layout(ctx)
        desc = Pango.FontDescription()
        desc.set_family(family)
        desc.set_absolute_size(size * Pango.SCALE)
        desc.set_style(Pango.Style.ITALIC if italic else Pango.Style.NORMAL)
        self.layout.set_font_description(desc)
        self.layout.set_text(text, -1)

        ink, logical = self.layout.get_extents()
        self.baseline = self.layout.get_baseline() / Pango.SCALE
        self.w = logical.width / Pango.SCALE
        if ink.height <= 0:  # a space: no ink, but it still advances
            self.a = self.d = 0.0
        else:
            self.a = self.baseline - ink.y / Pango.SCALE
            self.d = (ink.y + ink.height) / Pango.SCALE - self.baseline

    def draw(self, ctx, x, y):
        ctx.set_source_rgb(*self.color)
        ctx.move_to(x, y - self.baseline)
        PangoCairo.show_layout(ctx, self.layout)


class HBox(Box):
    def __init__(self, items):
        self.items = [i for i in items if i is not None]
        self.w = sum(i.w for i in self.items)
        self.a = max([i.a for i in self.items], default=0.0)
        self.d = max([i.d for i in self.items], default=0.0)

    def draw(self, ctx, x, y):
        for item in self.items:
            item.draw(ctx, x, y)
            x += item.w


class Shift(Box):
    """A box moved off its own baseline -- how a limit or a script is placed."""

    def __init__(self, inner, dx=0.0, dy=0.0):
        self.inner, self.dx, self.dy = inner, dx, dy
        self.w = inner.w + dx
        self.a = inner.a - dy
        self.d = inner.d + dy

    def draw(self, ctx, x, y):
        self.inner.draw(ctx, x + self.dx, y + self.dy)


class SupSub(Box):
    """base with a superscript and/or subscript hung off its right."""

    def __init__(self, base, sup, sub, size):
        self.base, self.sup, self.sub = base, sup, sub
        # A tall base pushes its superscript up: SUP_MIN is the floor for an
        # x-height base like `n`, the second term is what lifts the ² in (KL)².
        self.rise = max(SUP_MIN * size, base.a - SUP_DROP * size) if sup else 0.0
        self.drop = max(SUB_MIN * size, base.d + SUB_GAP * size) if sub else 0.0

        self.w = base.w + max(sup.w if sup else 0.0, sub.w if sub else 0.0)
        self.a = base.a
        self.d = base.d
        if sup:
            self.a = max(self.a, self.rise + sup.a)
            self.d = max(self.d, sup.d - self.rise)
        if sub:
            self.d = max(self.d, self.drop + sub.d)
            self.a = max(self.a, sub.a - self.drop)

    def draw(self, ctx, x, y):
        self.base.draw(ctx, x, y)
        sx = x + self.base.w
        if self.sup:
            self.sup.draw(ctx, sx, y - self.rise)
        if self.sub:
            self.sub.draw(ctx, sx, y + self.drop)


class Frac(Box):
    def __init__(self, num, den, size):
        self.num, self.den, self.size = num, den, size
        self.rule = RULE * size
        self.axis = AXIS * size
        pad = FRAC_PAD * size
        self.inner_w = max(num.w, den.w)
        self.w = self.inner_w + 2 * pad
        self.pad = pad
        gap = FRAC_GAP * size
        self.num_base = self.axis + self.rule / 2 + gap + num.d
        self.den_base = self.axis - self.rule / 2 - gap - den.a
        self.a = self.num_base + num.a
        self.d = -self.den_base + den.d

    def draw(self, ctx, x, y):
        self.num.draw(ctx, x + self.pad + (self.inner_w - self.num.w) / 2, y - self.num_base)
        self.den.draw(ctx, x + self.pad + (self.inner_w - self.den.w) / 2, y - self.den_base)
        ctx.set_source_rgb(*self.color)
        ctx.rectangle(x, y - self.axis - self.rule / 2, self.w, self.rule)
        ctx.fill()

    color = (1, 1, 1)


class Sqrt(Box):
    """A radical drawn as a path, so it grows to whatever is under it.

    CMU Serif's √ is one fixed size; TeX swaps in progressively larger glyphs
    and then extends a rule. Drawing it is less code than either and stretches
    continuously, which is what \\sqrt{\\frac{k}{m}} needs.
    """

    def __init__(self, inner, size, color):
        self.inner, self.size, self.color = inner, size, color
        self.rule = RULE * size
        self.gap = 0.16 * size  # clearance between vinculum and content
        self.hook_w = 0.52 * size
        self.pad = 0.10 * size  # bearing after the content, under the vinculum
        # The surd spans the content plus the vinculum above it.
        self.height = inner.a + inner.d + self.gap + self.rule
        self.w = self.hook_w + inner.w + self.pad
        self.a = inner.a + self.gap + self.rule
        self.d = inner.d

    def draw(self, ctx, x, y):
        self.inner.draw(ctx, x + self.hook_w, y)
        top = y - self.a
        bottom = y + self.d
        T = bottom - top
        W = self.hook_w
        t = self.rule

        ctx.set_source_rgb(*self.color)
        ctx.set_line_cap(cairo.LINE_CAP_BUTT)
        ctx.set_line_join(cairo.LINE_JOIN_MITER)

        # The thin entry tick, then the thick ascender: a Computer Modern surd
        # is not one uniform stroke, and drawing it as one reads as a tick mark.
        ctx.set_line_width(t * 0.62)
        ctx.move_to(x, top + 0.66 * T)
        ctx.line_to(x + 0.30 * W, top + 0.57 * T)
        ctx.line_to(x + 0.50 * W, bottom)
        ctx.stroke()

        ctx.set_line_width(t * 1.5)
        ctx.move_to(x + 0.50 * W, bottom)
        ctx.line_to(x + 0.86 * W, top + t / 2)
        ctx.stroke()

        # Vinculum, starting inside the ascender so the join is covered.
        ctx.rectangle(x + 0.80 * W, top, self.w - 0.80 * W, t)
        ctx.fill()


class Delim(Box):
    """Parentheses grown to fit their contents, centred on the math axis."""

    def __init__(self, ctx, inner, size, color):
        self.inner = inner
        axis = AXIS * size
        # How tall the parens must be to clear the content either side of the
        # axis, doubled so they stay symmetric about it, plus a little air.
        reach = max(inner.a - axis, inner.d + axis)
        target = 2 * reach + 0.16 * size

        probe = Run(ctx, "(", size, color=color)
        natural = probe.h or size
        scale = max(1.0, target / natural)
        psize = size * scale

        self.left = Run(ctx, "(", psize, color=color)
        self.right = Run(ctx, ")", psize, color=color)
        # Centre the paren's own ink on the axis rather than trusting its
        # baseline, which sits low by design in the text font.
        self.offset = (self.left.a - self.left.h / 2) - axis

        self.w = self.left.w + inner.w + self.right.w
        self.a = max(inner.a, self.left.a - self.offset)
        self.d = max(inner.d, self.left.d + self.offset)

    def draw(self, ctx, x, y):
        self.left.draw(ctx, x, y + self.offset)
        self.inner.draw(ctx, x + self.left.w, y)
        self.right.draw(ctx, x + self.left.w + self.inner.w, y + self.offset)


class BigOp(Box):
    """A large operator with its limits set above and below -- \\sum."""

    def __init__(self, op, upper, lower, size):
        self.op, self.upper, self.lower = op, upper, lower
        gap = LIMIT_GAP * size
        self.w = max(op.w, upper.w if upper else 0.0, lower.w if lower else 0.0)
        self.op_x = (self.w - op.w) / 2
        self.a = op.a
        self.d = op.d
        if upper:
            self.up_x = (self.w - upper.w) / 2
            self.up_base = op.a + gap + upper.d
            self.a = self.up_base + upper.a
        if lower:
            self.lo_x = (self.w - lower.w) / 2
            self.lo_base = op.d + gap + lower.a
            self.d = self.lo_base + lower.d

    def draw(self, ctx, x, y):
        self.op.draw(ctx, x + self.op_x, y)
        if self.upper:
            self.upper.draw(ctx, x + self.up_x, y - self.up_base)
        if self.lower:
            self.lower.draw(ctx, x + self.lo_x, y + self.lo_base)


class Prose(Box):
    """Lines of type, for the wallpapers that are words rather than math.

    `scales` sizes each line relative to the block, so an attribution can sit
    smaller under the line it belongs to. Leading between two lines is blended
    from both their scales, otherwise a small line following a large one drifts
    away from it.
    """

    def __init__(self, ctx, lines, size, leading=1.32, align="center", family=FAMILY,
                 scales=None):
        scales = list(scales or [1.0] * len(lines))
        self.rows, self.offsets = [], []
        y, previous = 0.0, None
        for segments, scale in zip(lines, scales):
            row_size = size * scale
            row = HBox([
                Run(ctx, text, row_size, italic=False, color=color, family=family)
                for text, color in segments
            ])
            if previous is not None:
                y += leading * size * (previous + scale) / 2
            self.rows.append(row)
            self.offsets.append(y)
            previous = scale

        self.align = align
        self.w = max([r.w for r in self.rows], default=0.0)
        self.a = self.rows[0].a if self.rows else 0.0
        self.d = max([off + r.d for off, r in zip(self.offsets, self.rows)], default=0.0)

    def draw(self, ctx, x, y):
        for row, off in zip(self.rows, self.offsets):
            if self.align == "center":
                rx = x + (self.w - row.w) / 2
            elif self.align == "right":
                rx = x + (self.w - row.w)
            else:
                rx = x
            row.draw(ctx, rx, y + off)


# -------------------------------------------------------------------- parser --
class _Parser:
    """LaTeX-subset source -> a Box tree.

    Understood: \\frac \\sqrt \\p (auto-sized parens) \\mathrm \\a (accent
    colour) \\text, ^ and _, the SYMBOLS table, and the SPACES table. A bare
    Latin letter is a variable and comes out italic; digits and operators are
    upright, as in real math mode.
    """

    def __init__(self, ctx, src, size, palette, level=0):
        self.ctx, self.src, self.i = ctx, src, 0
        self.size = size
        self.level = level  # 0 = display, 1 = script, 2+ = scriptscript
        self.fg = palette["fg"]
        self.accent = palette["accent"]

    # -- lexing helpers
    def eof(self):
        return self.i >= len(self.src)

    def peek(self):
        return "" if self.eof() else self.src[self.i]

    def command(self):
        """Read a \\name (or a \\, style single-character control symbol)."""
        self.i += 1  # the backslash
        if self.eof():
            return ""
        if not self.src[self.i].isalpha():
            ch = self.src[self.i]
            self.i += 1
            return ch
        start = self.i
        while not self.eof() and self.src[self.i].isalpha():
            self.i += 1
        return self.src[start:self.i]

    def group(self, size, upright, color):
        """A {...} group, or the single atom that follows if there is no brace."""
        while self.peek() == " ":
            self.i += 1
        if self.peek() == "{":
            self.i += 1
            depth, start = 1, self.i
            while not self.eof() and depth:
                if self.src[self.i] == "{":
                    depth += 1
                elif self.src[self.i] == "}":
                    depth -= 1
                self.i += 1
            body = self.src[start:self.i - 1]
            level = self.level + (1 if size < self.size else 0)
            return _Parser(
                self.ctx, body, size, {"fg": color, "accent": self.accent}, level
            ).parse(upright=upright)
        return self.atom(size, upright, color)

    # -- the grammar
    def parse(self, upright=False):
        items = self.sequence(self.size, upright, self.fg)
        # The TeXbook: medmuskip and thickmuskip are not inserted in script or
        # scriptscript styles. Without this the `n = 1` under a summation sets
        # as loosely as a display relation and the limit reads as an equation.
        if self.level:
            return HBox(items)
        return HBox(_spaced(items, self.size))

    def sequence(self, size, upright, color):
        out = []
        while not self.eof():
            if self.peek() == "}":
                break
            box = self.scripted(size, upright, color)
            if box is not None:
                out.append(box)
        return out

    def scripted(self, size, upright, color):
        """An atom, plus any ^ and _ that follow it."""
        base = self.atom(size, upright, color)
        if base is None:
            return None
        sup = sub = None
        sub_size = size * (SCRIPT if self.level == 0 else SCRIPTSCRIPT)
        while self.peek() in ("^", "_"):
            which = self.peek()
            self.i += 1
            box = self.group(sub_size, upright, color)
            if which == "^":
                sup = box
            else:
                sub = box
        if sup is None and sub is None:
            return base
        if isinstance(base, BigOp):
            # \sum already carries its limits; a stray script goes beside it.
            return SupSub(base, sup, sub, size)
        return SupSub(base, sup, sub, size)

    def atom(self, size, upright, color):
        if self.eof():
            return None
        ch = self.peek()

        if ch == "{":
            return self.group(size, upright, color)
        if ch == "\\":
            return self.control(size, upright, color)
        if ch in ("^", "_", "}"):
            return None

        self.i += 1
        if ch == " ":
            return None  # source whitespace is not a space in math mode
        if ch == "-":
            ch = "−"  # a real minus, not a hyphen
        italic = ch.isalpha() and not upright
        return Run(self.ctx, ch, size, italic=italic, color=color)

    def control(self, size, upright, color):
        name = self.command()

        if name in SPACES:
            return Kern(SPACES[name] * size)
        if name == "frac":
            sub_size = size if size >= self.size else size
            num = self.group(sub_size, upright, color)
            den = self.group(sub_size, upright, color)
            frac = Frac(num, den, size)
            frac.color = color
            return frac
        if name == "sqrt":
            return Sqrt(self.group(size, upright, color), size, color)
        if name == "p":
            return Delim(self.ctx, self.group(size, upright, color), size, color)
        if name == "mathrm":
            return self.group(size, True, color)
        if name == "a":
            return self.group(size, upright, self.accent)
        if name == "text":
            inner = self.group(size, True, color)
            return inner
        if name in FUNCTIONS:
            return HBox([Kern(THIN * size), Run(self.ctx, name, size, italic=False, color=color)])
        if name in SYMBOLS:
            glyph, up, mult = SYMBOLS[name]
            op = Run(self.ctx, glyph, size * mult, italic=not up, color=color)
            if name in LIMITS_ABOVE:
                lim_size = size * SCRIPT
                upper = lower = None
                while self.peek() in ("^", "_"):
                    which = self.peek()
                    self.i += 1
                    box = self.group(lim_size, upright, color)
                    if which == "^":
                        upper = box
                    else:
                        lower = box
                return BigOp(op, upper, lower, size)
            return op

        # Unknown control sequence: set it upright rather than dropping it, so
        # a typo in the catalogue is visible in the output instead of silent.
        return Run(self.ctx, name, size, italic=False, color=color)


TALL = (Frac, Sqrt, Delim, BigOp)


def _spaced(items, size):
    """Insert TeX's inter-atom spacing: medium around relations, thin around
    binary operators. Nothing at the ends, and nothing next to an existing kern.

    Plus one rule TeX gets from its atom classes and this does not: two tall
    atoms set flush against each other read as a single block. Darcy-Weisbach's
    L/D and v^2/2g share a rule height, so without a gap they look like one
    four-storey fraction rather than two factors.
    """
    out = []
    for idx, box in enumerate(items):
        prev = items[idx - 1] if idx else None
        kind = _class_of(box)
        if idx and not isinstance(prev, Kern):
            if kind:
                out.append(Kern((MED if kind == "rel" else THIN) * size))
            elif _class_of(prev) is None and (
                isinstance(prev, BigOp) or (isinstance(prev, TALL) and isinstance(box, TALL))
            ):
                out.append(Kern(THIN * size))
        out.append(box)
        if kind and idx + 1 < len(items) and not isinstance(items[idx + 1], Kern):
            out.append(Kern((MED if kind == "rel" else THIN) * size))
    return out


def _class_of(box):
    text = getattr(box, "text", None)
    if text in RELATIONS:
        return "rel"
    if text in BINARIES:
        return "bin"
    return None


# ------------------------------------------------------------------ rendering --
def build(ctx, source, size, fg, accent):
    """Parse `source` into a Box at the given nominal size."""
    return _Parser(ctx, source, size, {"fg": fg, "accent": accent}).parse()


def measure(draw, nominal=100.0):
    """Ink bounds of `draw(ctx)` in nominal units, via a recording surface.

    A recording surface answers ink_extents() without ever rasterising, so the
    measuring pass costs nothing and is exact.
    """
    rec = cairo.RecordingSurface(cairo.CONTENT_COLOR_ALPHA, None)
    ctx = cairo.Context(rec)
    ctx.set_font_options(font_options())
    draw(ctx)
    return rec.ink_extents()


def fit(ctx, draw, frame, width_frac, height_frac):
    """Draw `draw(ctx)` scaled and centred so its ink fills the given fractions.

    This is the whole composition rule, in one place: measure the real ink,
    scale it so the ink box is `width_frac` of the frame (backing off if that
    would make it taller than `height_frac`), then centre the *ink* box -- not
    the layout box, whose side bearings and font descent would push it visibly
    off centre.

    The two caps do different jobs. Height is the one that governs a compact
    expression -- the original hand-made wallpaper sits at 43.5% of frame
    height -- and width is the backstop for a long one like Terzaghi's bearing
    capacity, which would otherwise run off the screen. Width is deliberately
    the looser of the two: cap it near the height's value and every wide
    expression shrinks until its type is half the size of everything else in
    the folder, which reads as a mistake rather than as a set.
    """
    frame_w, frame_h = frame
    ix, iy, iw, ih = measure(draw)
    if iw <= 0 or ih <= 0:
        return
    scale = min(frame_w * width_frac / iw, frame_h * height_frac / ih)

    ctx.save()
    ctx.set_font_options(font_options())
    ctx.translate(frame_w / 2 - scale * (ix + iw / 2), frame_h / 2 - scale * (iy + ih / 2))
    ctx.scale(scale, scale)
    draw(ctx)
    ctx.restore()


def draw_expression(source, frame, fg, accent, width_frac=0.66, height_frac=0.455):
    """A ready-made `draw(ctx)` for one math expression, fitted to the frame."""

    def paint(ctx):
        def body(c):
            box = build(c, source, 100.0, fg, accent)
            box.draw(c, 0.0, 0.0)

        fit(ctx, body, frame, width_frac, height_frac)

    return paint


def draw_prose(lines, frame, fg, accent, dim=None, width_frac=0.66, height_frac=0.455,
               leading=1.32, family=FAMILY, scales=None):
    """The same, for wallpapers that are words.

    Inside a line, \\a{...} paints that span in the accent colour and \\d{...}
    in the dim one -- enough markup for an accented word and an attribution.
    """

    def paint(ctx):
        def body(c):
            segments = [_split_accent(line, fg, accent, dim or fg) for line in lines]
            Prose(c, segments, 100.0, leading=leading, family=family, scales=scales).draw(
                c, 0.0, 0.0
            )

        fit(ctx, body, frame, width_frac, height_frac)

    return paint


def _split_accent(line, fg, accent, dim):
    """'to \\a{build} it' -> [('to ', fg), ('build', accent), (' it', fg)]."""
    marks = {"\\a{": accent, "\\d{": dim}
    out, i = [], 0
    while i < len(line):
        hits = [(line.find(tag, i), tag) for tag in marks]
        hits = [(at, tag) for at, tag in hits if at >= 0]
        if not hits:
            break
        at, tag = min(hits)
        close = line.find("}", at)
        if close < 0:
            break
        if at > i:
            out.append((line[i:at], fg))
        out.append((line[at + len(tag):close], marks[tag]))
        i = close + 1
    if i < len(line):
        out.append((line[i:], fg))
    return out or [("", fg)]


def surface(frame, bg):
    """A new image surface flooded with the background colour."""
    width, height = frame
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, width, height)
    ctx = cairo.Context(surf)
    ctx.set_source_rgb(*bg)
    ctx.paint()
    ctx.set_font_options(font_options())
    return surf, ctx


def hypot(dx, dy):
    return math.hypot(dx, dy)
