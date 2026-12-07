"""walldraw -- the line diagrams in the wallpaper collection.

One draw_<name>(ctx, palette) per diagram, collected in DIAGRAMS. Each draws in
its own natural units into an unscaled context; bin/wall-gen hands the result to
mathtype.fit(), which measures the real ink and scales and centres it exactly as
it does an equation. So a diagram and a formula sit identically in frame and
neither has to know the output resolution.

Three weights, consistently: the subject of the drawing -- the curve the diagram
exists to show -- is ACCENT and heaviest; the structure it happens to is FG2;
dimension lines, hatching and ground are FG3 and thinnest. Labels are set
through mathtype, so a sigma on an axis here is the same sigma as in an
equation.
"""

import math

import cairo

import mathtype as mt

# Nominal units. Everything below is drawn inside roughly this box; fit() does
# the rest, so these numbers only ever have to look right relative to each other.
W = 1000.0

LW_SUBJECT = 5.0
LW_STRUCTURE = 4.0
LW_AUX = 2.2
LABEL = 46.0

DIAGRAMS = {}


def diagram(name):
    def register(fn):
        DIAGRAMS[name] = fn
        return fn

    return register


# ------------------------------------------------------------------- helpers --
def _stroke(ctx, color, width, dash=None):
    ctx.set_source_rgb(*color)
    ctx.set_line_width(width)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.set_dash(dash or [])


def polyline(ctx, points, color, width, dash=None, close=False):
    if len(points) < 2:
        return
    _stroke(ctx, color, width, dash)
    ctx.move_to(*points[0])
    for point in points[1:]:
        ctx.line_to(*point)
    if close:
        ctx.close_path()
    ctx.stroke()
    ctx.set_dash([])


def curve(ctx, fn, t0, t1, color, width, steps=160, dash=None):
    """Sample fn(t) -> (x, y) and stroke it."""
    polyline(ctx, [fn(t0 + (t1 - t0) * i / steps) for i in range(steps + 1)], color, width, dash)


def arrowhead(ctx, x, y, angle, color, size=16.0):
    """A filled head at (x, y) pointing along `angle`."""
    ctx.set_source_rgb(*color)
    ctx.set_dash([])
    spread = 0.38
    ctx.move_to(x, y)
    ctx.line_to(x - size * math.cos(angle - spread), y - size * math.sin(angle - spread))
    ctx.line_to(x - size * 0.78 * math.cos(angle), y - size * 0.78 * math.sin(angle))
    ctx.line_to(x - size * math.cos(angle + spread), y - size * math.sin(angle + spread))
    ctx.close_path()
    ctx.fill()


def arrow(ctx, x1, y1, x2, y2, color, width=LW_AUX, size=16.0):
    polyline(ctx, [(x1, y1), (x2, y2)], color, width)
    arrowhead(ctx, x2, y2, math.atan2(y2 - y1, x2 - x1), color, size)


def dimension(ctx, x1, y1, x2, y2, color, size=14.0):
    """A measured span: a line with a head at each end."""
    polyline(ctx, [(x1, y1), (x2, y2)], color, LW_AUX)
    angle = math.atan2(y2 - y1, x2 - x1)
    arrowhead(ctx, x2, y2, angle, color, size)
    arrowhead(ctx, x1, y1, angle + math.pi, color, size)


def hatch(ctx, x1, x2, y, color, depth=26.0, step=26.0):
    """Ground hatching under a horizontal line -- the usual 45 degree ticks."""
    _stroke(ctx, color, LW_AUX)
    x = x1
    while x < x2:
        ctx.move_to(x, y)
        ctx.line_to(x - depth, y + depth)
        x += step
    ctx.stroke()


def label(ctx, source, x, y, color, accent, size=LABEL, anchor="c"):
    """Set a math label, positioned by anchor rather than by baseline.

    anchor is one or two of l/r/c for x and t/b/c for y, so a diagram can say
    "centred under this point" without doing the box arithmetic itself.
    """
    box = mt.build(ctx, source, size, color, accent)
    ax, ay = (anchor + "cc")[:2] if len(anchor) < 2 else anchor
    dx = {"l": 0.0, "c": -box.w / 2, "r": -box.w}[ax]
    dy = {"t": box.a, "c": (box.a - box.d) / 2, "b": -box.d}[ay]
    box.draw(ctx, x + dx, y + dy)


def pin_support(ctx, x, y, color, size=34.0):
    """Triangle on a hatched base -- a pinned support."""
    polyline(
        ctx,
        [(x, y), (x - size * 0.62, y + size), (x + size * 0.62, y + size), (x, y)],
        color, LW_STRUCTURE, close=True,
    )
    polyline(ctx, [(x - size, y + size), (x + size, y + size)], color, LW_STRUCTURE)
    hatch(ctx, x - size * 0.8, x + size * 1.2, y + size, color, depth=16.0, step=16.0)


def roller_support(ctx, x, y, color, size=34.0):
    """Triangle on rollers -- free to translate."""
    polyline(
        ctx,
        [(x, y), (x - size * 0.62, y + size * 0.74), (x + size * 0.62, y + size * 0.74), (x, y)],
        color, LW_STRUCTURE, close=True,
    )
    _stroke(ctx, color, LW_STRUCTURE)
    for offset in (-size * 0.34, size * 0.34):
        ctx.new_sub_path()
        ctx.arc(x + offset, y + size * 0.87, size * 0.13, 0, 2 * math.pi)
    ctx.stroke()
    polyline(ctx, [(x - size, y + size), (x + size, y + size)], color, LW_STRUCTURE)
    hatch(ctx, x - size * 0.8, x + size * 1.2, y + size, color, depth=16.0, step=16.0)


def fixed_base(ctx, x, y, color, half=40.0):
    polyline(ctx, [(x - half, y), (x + half, y)], color, LW_STRUCTURE)
    hatch(ctx, x - half + 6, x + half + 20, y, color, depth=18.0, step=18.0)


# ------------------------------------------------------------------ diagrams --
@diagram("simply-supported-beam")
def simply_supported_beam(ctx, p):
    """A simply supported span under a uniform load, and how it sags.

    The deflected shape is the real fourth-order curve, y ~ x(L^3 - 2Lx^2 + x^3),
    not a parabola or a sine -- it is the subject of the drawing, so it should be
    the shape the equation beside it in the folder actually predicts.
    """
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    span, y0 = W, 0.0

    load_y = y0 - 118
    polyline(ctx, [(0, load_y), (span, load_y)], dim, LW_STRUCTURE)
    for i in range(11):
        x = span * i / 10
        arrow(ctx, x, load_y, x, y0 - 14, dim, LW_AUX, 14.0)
    label(ctx, "w", span / 2, load_y - 34, fg, ac, anchor="cb")

    polyline(ctx, [(0, y0), (span, y0)], p["struct"], LW_STRUCTURE * 1.5)
    pin_support(ctx, 0, y0, p["struct"])
    roller_support(ctx, span, y0, p["struct"])

    peak = 150.0

    def shape(t):
        # normalised x(L^3 - 2Lx^2 + x^3) / its own maximum at midspan
        y = t * (1 - 2 * t * t + t ** 3) / 0.3125
        return (span * t, y0 + peak * y)

    curve(ctx, shape, 0.0, 1.0, ac, LW_SUBJECT)
    label(ctx, r"\delta", span / 2 + 34, y0 + peak * 0.62, ac, ac, anchor="lc")
    arrow(ctx, span / 2, y0 + 8, span / 2, y0 + peak, ac, LW_AUX, 14.0)

    dim_y = y0 + peak + 130
    dimension(ctx, 0, dim_y, span, dim_y, dim)
    label(ctx, "L", span / 2, dim_y - 24, dim, ac, anchor="cb")


@diagram("catenary-bridge")
def catenary_bridge(ctx, p):
    """A suspension span: towers, deck, and the cable's true catenary."""
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    span = W
    deck_y = 0.0
    tower_top = -300.0

    # y = a cosh(x/a), shifted so the tower tops sit at tower_top.
    a = 260.0
    half = span / 2
    top = math.cosh(half / a)

    def cable(t):
        x = -half + span * t
        sag = (math.cosh(x / a) - 1) / (top - 1)
        return (half + x, deck_y + tower_top * sag)

    # Towers as portal frames rather than single strokes: at one line each
    # they read as hangers that happen to be longer than the rest.
    for x in (0.0, span):
        for leg in (-16.0, 16.0):
            polyline(ctx, [(x + leg, deck_y + 46), (x + leg, tower_top - 26)],
                     p["struct"], LW_STRUCTURE)
        polyline(ctx, [(x - 26, tower_top - 26), (x + 26, tower_top - 26)],
                 p["struct"], LW_STRUCTURE)
        polyline(ctx, [(x - 16, tower_top + 120), (x + 16, tower_top + 120)],
                 p["struct"], LW_AUX)
    polyline(ctx, [(-70, deck_y), (span + 70, deck_y)], p["struct"], LW_STRUCTURE * 1.3)
    hatch(ctx, -70, 6, deck_y + 46, dim, depth=20.0, step=20.0)
    hatch(ctx, span - 6, span + 70, deck_y + 46, dim, depth=20.0, step=20.0)

    for i in range(1, 20):
        t = i / 20
        hx, hy = cable(t)
        if abs(hy - deck_y) > 12:
            polyline(ctx, [(hx, hy), (hx, deck_y)], ac, LW_AUX)
    curve(ctx, cable, 0.0, 1.0, ac, LW_SUBJECT)

    label(ctx, r"y = a\cosh\frac{x}{a}", half, tower_top - 110, ac, ac, anchor="cb")


@diagram("rose-curve")
def rose_curve(ctx, p):
    """The rhodonea r = cos 4θ: eight petals out of one cosine.

    An even k traces 2k petals over a full turn, so the curve closes on itself
    and needs no seam. The dashed circle is the r = 1 the petals touch, and the
    two axes are there because without them it reads as a flower, not a plot.
    """
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    radius = 300.0
    k = 4

    axis = radius + 90
    polyline(ctx, [(-axis, 0), (axis, 0)], dim, LW_AUX)
    polyline(ctx, [(0, -axis), (0, axis)], dim, LW_AUX)
    _stroke(ctx, dim, LW_AUX, dash=[10, 14])
    ctx.new_sub_path()
    ctx.arc(0, 0, radius, 0, 2 * math.pi)
    ctx.stroke()
    ctx.set_dash([])

    def petal(t):
        theta = 2 * math.pi * t
        r = radius * math.cos(k * theta)
        return (r * math.cos(theta), -r * math.sin(theta))

    curve(ctx, petal, 0.0, 1.0, ac, LW_SUBJECT, steps=1440)

    label(ctx, r"r = \a{\cos\,4\theta}", 0, axis + 44, fg, ac, size=58.0, anchor="ct")


@diagram("buckling-modes")
def buckling_modes(ctx, p):
    """Euler's four end conditions, each with its effective-length factor.

    The buckled shapes are the mode shapes themselves, so the K underneath each
    is the number that shape actually produces.
    """
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    height = 540.0
    pitch = 310.0
    amp = 116.0

    cases = [
        ("pinned", "pinned", lambda t: math.sin(math.pi * t), "K = 1"),
        ("fixed", "fixed", lambda t: (1 - math.cos(2 * math.pi * t)) / 2, "K = 0.5"),
        # t^2(1-t): no displacement or slope at the fixed base, no
        # displacement at the pinned head -- the fixed-pinned mode in character,
        # without solving its transcendental.
        ("fixed", "pinned", lambda t: t * t * (1 - t) / (4 / 27), "K = 0.7"),
        ("fixed", "free", lambda t: 1 - math.cos(math.pi * t / 2), "K = 2"),
    ]

    for i, (bottom, top, mode, k) in enumerate(cases):
        cx = i * pitch
        base = 0.0
        head = -height

        polyline(ctx, [(cx, base), (cx, head)], dim, LW_AUX, dash=[12, 14])

        curve(
            ctx,
            lambda t, cx=cx, mode=mode: (cx + amp * mode(t), base - height * t),
            0.0, 1.0, ac, LW_SUBJECT,
        )

        if bottom == "fixed":
            fixed_base(ctx, cx, base, p["struct"], half=54)
        else:
            pin_support(ctx, cx, base, p["struct"], size=30)
        if top == "fixed":
            fixed_base(ctx, cx, head, p["struct"], half=54)
        elif top == "pinned":
            polyline(ctx, [(cx - 34, head), (cx + 34, head)], p["struct"], LW_STRUCTURE)
        else:
            # The load follows the tip it is applied to -- drawn at the
            # undeflected centreline it reads as belonging to no column.
            tip = cx + amp * mode(1.0)
            arrow(ctx, tip, head - 96, tip, head - 18, p["struct"], LW_STRUCTURE, 18.0)

        label(ctx, k, cx, base + 118, fg, ac, anchor="ct")


@diagram("open-channel")
def open_channel(ctx, p):
    """A trapezoidal channel section: the shape Manning's equation is about."""
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    depth = 300.0
    bed = 340.0
    slope = 300.0  # horizontal run of each bank over the full depth
    top_half = bed / 2 + slope
    free = 70.0  # freeboard above the water surface

    bank = [
        (-top_half - free * slope / depth, -depth - free),
        (-bed / 2, 0.0),
        (bed / 2, 0.0),
        (top_half + free * slope / depth, -depth - free),
    ]
    polyline(ctx, bank, p["struct"], LW_STRUCTURE * 1.3)
    hatch(ctx, -bed / 2 - 30, bed / 2 + 30, 0.0, dim, depth=22.0, step=24.0)

    surface_half = bed / 2 + slope
    polyline(ctx, [(-surface_half, -depth), (surface_half, -depth)], ac, LW_SUBJECT)
    # A few slack lines under the surface read as water without filling the
    # section, which would put a bright block on a wallpaper.
    for i in range(1, 4):
        y = -depth + i * (depth / 4)
        w = (bed / 2) + slope * (1 - i / 4)
        polyline(ctx, [(-w * 0.82, y), (w * 0.82, y)], ac, LW_AUX, dash=[26, 30])

    dimension(ctx, surface_half + 90, -depth, surface_half + 90, 0.0, dim)
    label(ctx, "y", surface_half + 118, -depth / 2, fg, ac, anchor="lc")
    dimension(ctx, -bed / 2, 96, bed / 2, 96, dim)
    label(ctx, "b", 0, 120, fg, ac, anchor="ct")
    label(ctx, r"R = \frac{A}{P}", -surface_half - 150, -depth / 2, ac, ac, anchor="rc")


@diagram("wave-train")
def wave_train(ctx, p):
    """A wave train over a seabed, with the length and height that define it."""
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    length = 420.0
    amp = 105.0
    span = length * 2.5
    still = 0.0

    polyline(ctx, [(-40, still), (span + 40, still)], dim, LW_AUX, dash=[16, 16])
    curve(
        ctx,
        lambda t: (span * t, still - amp * math.sin(2 * math.pi * span * t / length)),
        0.0, 1.0, ac, LW_SUBJECT, steps=400,
    )

    bed_y = still + 300
    polyline(ctx, [(-40, bed_y), (span + 40, bed_y)], p["struct"], LW_STRUCTURE)
    hatch(ctx, -40, span + 60, bed_y, dim, depth=24.0, step=26.0)

    crest1 = length * 0.25
    crest2 = crest1 + length
    top = still - amp - 74
    for x in (crest1, crest2):
        polyline(ctx, [(x, still - amp), (x, top + 18)], dim, LW_AUX, dash=[10, 12])
    dimension(ctx, crest1, top, crest2, top, dim)
    label(ctx, "L", (crest1 + crest2) / 2, top - 24, fg, ac, anchor="cb")

    trough = crest1 + length / 2
    hx = span + 96
    polyline(ctx, [(crest1, still - amp), (hx + 24, still - amp)], dim, LW_AUX, dash=[10, 12])
    polyline(ctx, [(trough, still + amp), (hx + 24, still + amp)], dim, LW_AUX, dash=[10, 12])
    dimension(ctx, hx, still - amp, hx, still + amp, dim)
    label(ctx, "H", hx + 34, still, fg, ac, anchor="lc")

    dimension(ctx, -40, still + 20, -40, bed_y, dim)
    label(ctx, "d", -74, (still + bed_y) / 2, fg, ac, anchor="rc")


@diagram("mohrs-circle")
def mohrs_circle(ctx, p):
    """Mohr's circle: every stress state on a section, as one circle."""
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    radius = 240.0
    centre = 0.0

    axis = radius + 200
    arrow(ctx, -axis * 0.72, 0, axis, 0, dim, LW_AUX, 18.0)
    arrow(ctx, centre, axis * 0.86, centre, -axis * 0.86, dim, LW_AUX, 18.0)
    label(ctx, r"\sigma", axis + 34, 0, fg, ac, anchor="lc")
    label(ctx, r"\tau", centre - 34, -axis * 0.86 - 10, fg, ac, anchor="rb")

    _stroke(ctx, ac, LW_SUBJECT)
    ctx.new_sub_path()
    ctx.arc(centre, 0, radius, 0, 2 * math.pi)
    ctx.stroke()

    # Labelled outside the circle, not under the point: at radius the curve
    # passes straight through where a centred label would sit.
    for sign, name, anchor in ((-1, r"\sigma_2", "rc"), (1, r"\sigma_1", "lc")):
        x = centre + sign * radius
        ctx.set_source_rgb(*ac)
        ctx.new_sub_path()
        ctx.arc(x, 0, 8.0, 0, 2 * math.pi)
        ctx.fill()
        label(ctx, name, x + sign * 30, 62, fg, ac, anchor=anchor)

    theta = math.radians(52)
    px, py = centre + radius * math.cos(theta), -radius * math.sin(theta)
    polyline(ctx, [(centre, 0), (px, py)], ac, LW_STRUCTURE)
    ctx.set_source_rgb(*ac)
    ctx.arc(px, py, 8.0, 0, 2 * math.pi)
    ctx.fill()

    _stroke(ctx, dim, LW_AUX)
    ctx.new_sub_path()
    ctx.arc(centre, 0, 74.0, -theta, 0)
    ctx.stroke()
    label(ctx, r"2\theta", centre + 104, -40, dim, ac, size=38.0, anchor="lc")

    polyline(ctx, [(centre - radius - 40, -radius), (centre + radius + 40, -radius)],
             dim, LW_AUX, dash=[12, 14])
    label(ctx, r"\tau_{\mathrm{max}}", centre + radius + 56, -radius, ac, ac,
          size=38.0, anchor="lc")


@diagram("sfd-bmd")
def sfd_bmd(ctx, p):
    """The two diagrams that follow from one loaded span, stacked as drawn.

    Shear is the derivative of moment, so the SFD's zero crossing sits exactly
    under the BMD's peak -- which only reads if the three panels share an x
    scale, as they do here.
    """
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    span = W
    gap = 250.0

    # the span itself
    beam_y = 0.0
    polyline(ctx, [(0, beam_y), (span, beam_y)], p["struct"], LW_STRUCTURE * 1.4)
    pin_support(ctx, 0, beam_y, p["struct"], size=26)
    roller_support(ctx, span, beam_y, p["struct"], size=26)
    for i in range(9):
        x = span * i / 8
        arrow(ctx, x, beam_y - 74, x, beam_y - 12, dim, LW_AUX, 12.0)
    polyline(ctx, [(0, beam_y - 74), (span, beam_y - 74)], dim, LW_AUX)
    label(ctx, "w", span / 2, beam_y - 104, fg, ac, anchor="cb")

    # shear: linear, wL/2 down to -wL/2
    sfd_y = beam_y + gap
    height = 118.0
    polyline(ctx, [(0, sfd_y), (span, sfd_y)], dim, LW_AUX)
    polyline(ctx, [(0, sfd_y - height), (span, sfd_y + height)], p["struct"], LW_STRUCTURE)
    polyline(ctx, [(0, sfd_y), (0, sfd_y - height)], p["struct"], LW_STRUCTURE)
    polyline(ctx, [(span, sfd_y), (span, sfd_y + height)], p["struct"], LW_STRUCTURE)
    label(ctx, r"\frac{wL}{2}", -40, sfd_y - height, fg, ac, size=38.0, anchor="rc")
    label(ctx, r"\mathrm{SFD}", span + 60, sfd_y, p["struct"], ac, size=40.0, anchor="lc")

    # moment: the parabola, peaking at wL^2/8 where shear crosses zero
    bmd_y = sfd_y + gap
    peak = 150.0
    polyline(ctx, [(0, bmd_y), (span, bmd_y)], dim, LW_AUX)
    curve(ctx, lambda t: (span * t, bmd_y + peak * 4 * t * (1 - t)), 0.0, 1.0, ac, LW_SUBJECT)
    polyline(ctx, [(span / 2, bmd_y), (span / 2, bmd_y + peak)], dim, LW_AUX, dash=[10, 12])
    label(ctx, r"\frac{wL^2}{8}", span / 2, bmd_y + peak + 30, ac, ac, size=38.0, anchor="ct")
    label(ctx, r"\mathrm{BMD}", span + 60, bmd_y + peak / 2, ac, ac, size=40.0, anchor="lc")


@diagram("golden-spiral")
def golden_spiral(ctx, p):
    """The golden rectangle taken apart into squares, with the spiral it implies.

    Each step cuts the largest square off the current rectangle and draws the
    quarter arc inside it. The four cut directions cycle left, top, right,
    bottom, and each arc is placed so it starts exactly where the last one
    ended -- which is what makes the arcs read as one continuous curve rather
    than four per turn.
    """
    fg, dim, ac = p["fg"], p["dim"], p["accent"]
    phi = (1 + math.sqrt(5)) / 2
    x, y, w, h = 0.0, 0.0, 900.0, 900.0 / phi

    polyline(ctx, [(x, y), (x + w, y), (x + w, y + h), (x, y + h)], dim, LW_AUX, close=True)

    _stroke(ctx, ac, LW_SUBJECT)
    ctx.new_path()
    cuts = []
    for step in range(10):
        if min(w, h) < 2.0:
            break
        d = step % 4
        if d == 0:  # square off the left
            side = h
            ctx.arc(x + side, y + side, side, math.pi, 1.5 * math.pi)
            cuts.append([(x + side, y), (x + side, y + h)])
            x, w = x + side, w - side
        elif d == 1:  # square off the top
            side = w
            ctx.arc(x, y + side, side, 1.5 * math.pi, 2 * math.pi)
            cuts.append([(x, y + side), (x + w, y + side)])
            y, h = y + side, h - side
        elif d == 2:  # square off the right
            side = h
            ctx.arc(x + w - side, y, side, 0.0, 0.5 * math.pi)
            cuts.append([(x + w - side, y), (x + w - side, y + h)])
            w = w - side
        else:  # square off the bottom
            side = w
            ctx.arc(x + w, y + h - side, side, 0.5 * math.pi, math.pi)
            cuts.append([(x, y + h - side), (x + w, y + h - side)])
            h = h - side
    ctx.set_source_rgb(*ac)
    ctx.set_line_width(LW_SUBJECT)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.stroke()

    for cut in cuts:
        polyline(ctx, cut, dim, LW_AUX)

    label(ctx, r"\frac{a+b}{a} = \frac{a}{b} = \varphi", 900.0 / 2, h_full_label(),
          fg, ac, size=52.0, anchor="ct")


def h_full_label():
    return 900.0 / ((1 + math.sqrt(5)) / 2) + 96


@diagram("retaining-wall")
def retaining_wall(ctx, p):
    """A cantilever wall and the active pressure triangle it is designed for.

    The subject is the triangle: earth pressure is not a load you look up, it
    is a thing that grows linearly with depth, and the rest of the design --
    the taper, the heel, where the resultant lands -- follows from that shape.
    """
    fg, dim, ac, struct = p["fg"], p["dim"], p["accent"], p["struct"]

    H = 460.0  # stem height -- everything else is proportioned off it
    slab_t = 86.0
    toe, heel = -180.0, 270.0
    stem_top_w, stem_bot_w = 56.0, 100.0
    p_max = 235.0  # horizontal reach of the pressure diagram at the base

    # Founding level, and the backfill surface the pressure is measured from.
    polyline(ctx, [(toe - 320, slab_t), (heel + 260, slab_t)], struct, LW_STRUCTURE)
    hatch(ctx, toe - 320, heel + 260, slab_t, dim, depth=24.0, step=26.0)
    polyline(ctx, [(0.0, -H), (heel + 260, -H)], struct, LW_STRUCTURE)
    hatch(ctx, 30.0, heel + 260, -H, dim, depth=22.0, step=30.0)

    # The wall: base slab, then a stem tapering to the vertical back face at
    # x = 0, which is the face the pressure acts on.
    polyline(
        ctx,
        [(toe, 0.0), (heel, 0.0), (heel, slab_t), (toe, slab_t)],
        struct, LW_STRUCTURE, close=True,
    )
    polyline(
        ctx,
        [(0.0, -H), (0.0, 0.0), (-stem_bot_w, 0.0), (-stem_top_w, -H)],
        struct, LW_STRUCTURE, close=True,
    )

    # The triangle, and the arrows that say which way it pushes. Both accent:
    # this is the one thing the drawing exists to show.
    y_r = -H / 3  # the resultant acts at the centroid, a third of the way up
    polyline(ctx, [(0.0, -H), (p_max, 0.0), (0.0, 0.0)], ac, LW_SUBJECT)
    for i in range(1, 6):
        y = -H + i * (H / 6)
        if abs(y - y_r) < H / 12:  # the slot the resultant takes
            continue
        arrow(ctx, p_max * (y + H) / H, y, 10.0, y, ac, LW_AUX, size=15.0)

    arrow(ctx, p_max * 0.62, y_r, 10.0, y_r, ac, LW_SUBJECT, size=24.0)
    label(ctx, "P_a", p_max * 0.62 + 26, y_r, ac, ac, anchor="lc")

    dimension(ctx, heel + 300, -H, heel + 300, 0.0, dim)
    label(ctx, "H", heel + 330, -H / 2, fg, ac, anchor="lc")
    dimension(ctx, -stem_bot_w - 90, y_r, -stem_bot_w - 90, 0.0, dim, size=12.0)
    label(ctx, r"\frac{H}{3}", -stem_bot_w - 116, y_r / 2, dim, dim, size=38.0,
          anchor="rc")


@diagram("damped-wave")
def damped_wave(ctx, p):
    """Underdamped harmonic oscillation inside its exponential decay envelope."""
    fg, dim, ac, struct = p["fg"], p["dim"], p["accent"], p["struct"]
    span = 920.0
    amp = 230.0
    decay = 2.6
    cycles = 4.25

    # Axes
    arrow(ctx, -20.0, 0.0, span + 40.0, 0.0, struct, LW_AUX, size=15.0)
    arrow(ctx, 0.0, amp + 40.0, 0.0, -(amp + 45.0), struct, LW_AUX, size=15.0)
    label(ctx, "t", span + 60.0, 0.0, fg, ac, size=40.0, anchor="lc")
    label(ctx, "x(t)", -24.0, -(amp + 40.0), fg, ac, size=38.0, anchor="rc")

    # Exponential decay envelopes
    curve(ctx, lambda u: (u * span, -amp * math.exp(-decay * u)), 0.0, 1.0,
          dim, LW_AUX, steps=180, dash=[12.0, 10.0])
    curve(ctx, lambda u: (u * span, amp * math.exp(-decay * u)), 0.0, 1.0,
          dim, LW_AUX, steps=180, dash=[12.0, 10.0])

    # Damped sinusoid (subject)
    curve(
        ctx,
        lambda u: (u * span, -amp * math.exp(-decay * u) * math.cos(2 * math.pi * cycles * u)),
        0.0, 1.0, ac, LW_SUBJECT, steps=400,
    )

    # Envelope annotation
    u_lbl = 0.24
    y_lbl = -amp * math.exp(-decay * u_lbl)
    label(ctx, r"Ae^{-\zeta\omega_n t}", u_lbl * span + 36.0, y_lbl - 46.0,
          dim, ac, size=38.0, anchor="lb")


@diagram("venturi-tube")
def venturi_tube(ctx, p):
    """Converging-diverging Venturi meter with piezometer head drop at the throat."""
    fg, dim, ac, struct = p["fg"], p["dim"], p["accent"], p["struct"]
    r_wide, r_throat = 95.0, 44.0

    def half_h(x):
        if x <= 180.0:
            return r_wide
        if x <= 380.0:
            s = (x - 180.0) / 200.0
            return r_wide - (r_wide - r_throat) * (0.5 - 0.5 * math.cos(math.pi * s))
        if x <= 480.0:
            return r_throat
        if x <= 740.0:
            s = (x - 480.0) / 260.0
            return r_throat + (r_wide - r_throat) * (0.5 - 0.5 * math.cos(math.pi * s))
        return r_wide

    xs = [i * 920.0 / 220 for i in range(221)]
    polyline(ctx, [(x, -half_h(x)) for x in xs], struct, LW_STRUCTURE)
    polyline(ctx, [(x, half_h(x)) for x in xs], struct, LW_STRUCTURE)

    # Centreline + flow direction arrow
    polyline(ctx, [(-30.0, 0.0), (950.0, 0.0)], dim, LW_AUX, dash=[14.0, 10.0])
    arrow(ctx, 20.0, 0.0, 130.0, 0.0, dim, LW_AUX, size=15.0)
    arrow(ctx, 790.0, 0.0, 900.0, 0.0, dim, LW_AUX, size=15.0)

    # Three piezometer tubes (upstream, throat, downstream)
    stations = [(110.0, -310.0), (430.0, -145.0), (830.0, -270.0)]
    tube_w = 18.0
    top_y = -345.0
    for sx, hy in stations:
        ry = -half_h(sx)
        polyline(ctx, [(sx - tube_w / 2, ry), (sx - tube_w / 2, top_y)], struct, LW_AUX)
        polyline(ctx, [(sx + tube_w / 2, ry), (sx + tube_w / 2, top_y)], struct, LW_AUX)
        # Water column surface tick + vertical fill line in accent
        polyline(ctx, [(sx, ry), (sx, hy)], ac, LW_SUBJECT)
        polyline(ctx, [(sx - tube_w / 2 - 4, hy), (sx + tube_w / 2 + 4, hy)], ac, LW_STRUCTURE)

    # Hydraulic Grade Line across the three head levels
    polyline(ctx, stations, ac, LW_SUBJECT, dash=[12.0, 8.0])

    # Delta-h dimension between upstream head and throat head, placed cleanly
    # in the open space above the downstream HGL.
    x_dim = 545.0
    polyline(ctx, [(stations[0][0] + 18, stations[0][1]), (x_dim + 16, stations[0][1])],
             dim, LW_AUX, dash=[6.0, 6.0])
    polyline(ctx, [(stations[1][0] + 18, stations[1][1]), (x_dim + 16, stations[1][1])],
             dim, LW_AUX, dash=[6.0, 6.0])
    dimension(ctx, x_dim, stations[0][1], x_dim, stations[1][1], ac, size=14.0)
    label(ctx, r"\Delta h", x_dim + 24.0, stations[0][1] + 46.0,
          ac, ac, size=40.0, anchor="lc")

    label(ctx, r"v_1", 110.0, r_wide + 36.0, fg, ac, size=38.0, anchor="ct")
    label(ctx, r"v_2", 430.0, r_throat + 36.0, ac, ac, size=38.0, anchor="ct")


@diagram("parabolic-arch")
def parabolic_arch(ctx, p):
    """Two-hinged parabolic arch under uniform load with horizontal thrust."""
    fg, dim, ac, struct = p["fg"], p["dim"], p["accent"], p["struct"]
    span, rise = 860.0, 285.0

    # Parabolic arch rib (subject)
    curve(
        ctx,
        lambda u: (u * span, -4.0 * rise * u * (1.0 - u)),
        0.0, 1.0, ac, LW_SUBJECT, steps=200,
    )

    # Pinned abutments
    pin_support(ctx, 0.0, 0.0, struct, size=32.0)
    pin_support(ctx, span, 0.0, struct, size=32.0)

    # Uniformly distributed load above crown
    load_y = -(rise + 95.0)
    polyline(ctx, [(0.0, load_y), (span, load_y)], struct, LW_STRUCTURE)
    for i in range(9):
        u = i / 8.0
        x = u * span
        y_arch = -4.0 * rise * u * (1.0 - u)
        arrow(ctx, x, load_y, x, min(y_arch - 18.0, load_y + 72.0), dim, LW_AUX, size=13.0)
    label(ctx, "w", span / 2, load_y - 24.0, fg, ac, size=42.0, anchor="cb")

    # Horizontal thrust arrows at pins
    arrow(ctx, -110.0, 0.0, -24.0, 0.0, ac, LW_SUBJECT, size=18.0)
    arrow(ctx, span + 110.0, 0.0, span + 24.0, 0.0, ac, LW_SUBJECT, size=18.0)
    label(ctx, "H", -128.0, 0.0, ac, ac, size=42.0, anchor="rc")
    label(ctx, "H", span + 128.0, 0.0, ac, ac, size=42.0, anchor="lc")

    # Rise and span dimensions
    polyline(ctx, [(0.0, 0.0), (span, 0.0)], dim, LW_AUX, dash=[10.0, 10.0])
    dimension(ctx, span / 2, -rise + 10.0, span / 2, -4.0, dim, size=13.0)
    label(ctx, "h", span / 2 + 24.0, -rise / 2, fg, ac, size=40.0, anchor="lc")
    dimension(ctx, 0.0, 74.0, span, 74.0, dim, size=14.0)
    label(ctx, "L", span / 2, 104.0, fg, ac, size=40.0, anchor="ct")


@diagram("flow-net")
def flow_net(ctx, p):
    """Seepage flow net around a sheet-pile cutoff wall: streamlines + equipotentials."""
    fg, dim, ac, struct = p["fg"], p["dim"], p["accent"], p["struct"]
    half_w = 460.0
    pile_d = 195.0
    base_y = 370.0
    head_y = -105.0

    # Ground line & impermeable rock base
    polyline(ctx, [(-half_w, 0.0), (half_w, 0.0)], struct, LW_STRUCTURE)
    hatch(ctx, 18.0, half_w, 0.0, dim, depth=20.0, step=28.0)
    polyline(ctx, [(-half_w, base_y), (half_w, base_y)], struct, LW_STRUCTURE)
    hatch(ctx, -half_w, half_w, base_y, dim, depth=24.0, step=28.0)

    # Upstream impounded water surface
    polyline(ctx, [(-half_w, head_y), (-8.0, head_y)], ac, LW_AUX, dash=[12.0, 8.0])
    dimension(ctx, -half_w + 36.0, head_y, -half_w + 36.0, 0.0, dim, size=12.0)
    label(ctx, "H", -half_w + 62.0, head_y / 2, fg, ac, size=38.0, anchor="lc")

    # Sheet-pile cutoff wall
    polyline(
        ctx,
        [(-8.0, head_y - 30.0), (8.0, head_y - 30.0), (8.0, pile_d), (-8.0, pile_d)],
        struct, LW_STRUCTURE, close=True,
    )

    # Confocal streamlines sweeping UNDER the sheet-pile tip (subject).
    # Potential flow around a cutoff wall of depth d has foci at (0, +/-d):
    #   x = -d * sinh(mu) * cos(theta),  y = d * cosh(mu) * sin(theta)
    # so at theta = pi/2 (x = 0) every streamline clears y = d * cosh(mu) > d.
    d = pile_d
    mus = (0.48, 0.86, 1.16)
    for mu in mus:
        rx = d * math.sinh(mu)
        ry = d * math.cosh(mu)
        curve(
            ctx,
            lambda th, rx=rx, ry=ry: (-rx * math.cos(th), ry * math.sin(th)),
            0.0, math.pi, ac, LW_SUBJECT, steps=180,
        )
        # Flow arrow at the bottom of each streamline (theta = pi/2)
        arrowhead(ctx, 14.0, ry, 0.0, ac, size=16.0)

    # Orthogonal confocal hyperbolas (equipotentials): constant theta, mu >= 0.
    for ang_deg in (24, 48, 70, 110, 132, 156):
        th = math.radians(ang_deg)
        pts = []
        for i in range(45):
            mu = 1.24 * i / 44.0
            x = -d * math.sinh(mu) * math.cos(th)
            y = d * math.cosh(mu) * math.sin(th)
            if abs(x) <= half_w - 10.0 and 0.0 <= y <= base_y - 8.0:
                pts.append((x, y))
        polyline(ctx, pts, dim, LW_AUX, dash=[8.0, 8.0])

    label(ctx, r"\Psi", 0.0, base_y + 52.0, ac, ac, size=42.0, anchor="ct")


@diagram("pratt-truss")
def pratt_truss(ctx, p):
    """Six-panel Pratt truss with tension diagonals and bottom chord in accent."""
    fg, dim, ac, struct = p["fg"], p["dim"], p["accent"], p["struct"]
    panel = 155.0
    n = 6
    span = panel * n
    h = 215.0

    # Supports
    pin_support(ctx, 0.0, 0.0, struct, size=32.0)
    roller_support(ctx, span, 0.0, struct, size=32.0)

    # Compression members: top chord, inclined end posts, verticals
    polyline(
        ctx,
        [(0.0, 0.0), (panel, -h), (span - panel, -h), (span, 0.0)],
        struct, LW_STRUCTURE,
    )
    for i in range(1, n):
        x = i * panel
        polyline(ctx, [(x, 0.0), (x, -h)], struct, LW_STRUCTURE)

    # Tension members (subject): bottom chord + Pratt diagonals sloping toward centre
    polyline(ctx, [(0.0, 0.0), (span, 0.0)], ac, LW_SUBJECT)
    diagonals = [
        ((panel, -h), (2 * panel, 0.0)),
        ((2 * panel, -h), (3 * panel, 0.0)),
        ((4 * panel, -h), (3 * panel, 0.0)),
        ((5 * panel, -h), (4 * panel, 0.0)),
    ]
    for a, b in diagonals:
        polyline(ctx, [a, b], ac, LW_SUBJECT)

    # Panel point loads on top chord
    for i in range(1, n):
        x = i * panel
        arrow(ctx, x, -h - 76.0, x, -h - 10.0, dim, LW_AUX, size=15.0)
    label(ctx, "P", span / 2, -h - 92.0, fg, ac, size=40.0, anchor="cb")

    # Span dimension
    dimension(ctx, 0.0, 74.0, span, 74.0, dim, size=14.0)
    label(ctx, "L", span / 2, 102.0, fg, ac, size=40.0, anchor="ct")


@diagram("cycloid-curve")
def cycloid_curve(ctx, p):
    """Brachistochrone cycloid arc from A to B with its generating circle."""
    fg, dim, ac, struct = p["fg"], p["dim"], p["accent"], p["struct"]
    R = 190.0
    t_end = 3.65

    def pt(t):
        return (R * (t - math.sin(t)), R * (1.0 - math.cos(t)))

    ax, ay = pt(0.0)
    bx, by = pt(t_end)

    # Reference axes & direct straight chord A -> B
    polyline(ctx, [(-30.0, 0.0), (bx + 50.0, 0.0)], dim, LW_AUX, dash=[10.0, 10.0])
    polyline(ctx, [(ax, ay), (bx, by)], dim, LW_AUX, dash=[12.0, 10.0])

    # Rolling generating circle at t = 1.65 showing how the cycloid is traced
    t_c = 1.65
    cx, cy = R * t_c, R
    px, py = pt(t_c)
    _stroke(ctx, struct, LW_AUX)
    ctx.new_sub_path()
    ctx.arc(cx, cy, R, 0.0, 2 * math.pi)
    ctx.stroke()
    polyline(ctx, [(cx, cy), (px, py)], dim, LW_AUX)

    # The cycloid curve itself (subject)
    curve(ctx, pt, 0.0, t_end, ac, LW_SUBJECT, steps=220)

    # Endpoints A and B
    for x, y in ((ax, ay), (bx, by), (px, py)):
        ctx.set_source_rgb(*ac)
        ctx.new_sub_path()
        ctx.arc(x, y, 7.5, 0.0, 2 * math.pi)
        ctx.fill()

    label(ctx, "A", ax - 24.0, ay - 16.0, fg, ac, size=42.0, anchor="rb")
    label(ctx, "B", bx + 26.0, by, fg, ac, size=42.0, anchor="lc")
    label(ctx, r"\Delta t_{\mathrm{min}}", bx / 2 + 20.0, 2 * R + 54.0,
          ac, ac, size=42.0, anchor="ct")
