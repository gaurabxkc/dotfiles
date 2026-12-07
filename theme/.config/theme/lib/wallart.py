"""wallart -- full-bleed generative mathematical formula posters on Cairo.

Each poster renders a real mathematical/physical visualization across the full
2560x1600 canvas (strange attractors, wave interference fields, vortex
streamlines, Flamm's paraboloid gravity well, Maurer roses, Fourier epicycle
harmonics, KdV soliton ridges, Planck blackbody curves) paired with crisp
Computer Modern typography set through lib/mathtype.py.

Every colour comes from the active theme's palette and respects MODE=dark|light
so every poster stays within wall-audit's luminance rules by construction.
"""

import math
import cairo
import numpy as np

import mathtype as mt

POSTERS = {}


def poster(name):
    def register(fn):
        POSTERS[name] = fn
        return fn
    return register


# ------------------------------------------------------------------ helpers --
def _mix(c1, c2, t):
    t = max(0.0, min(1.0, t))
    return (
        c1[0] * (1.0 - t) + c2[0] * t,
        c1[1] * (1.0 - t) + c2[1] * t,
        c1[2] * (1.0 - t) + c2[2] * t,
    )


def _fill_backdrop(ctx, W, H, p, glow_center=(0.62, 0.48), glow_strength=0.14):
    """Full-bleed canvas with subtle ambient radial light + fine editorial vignette."""
    bg0, ac, ac2 = p["bg0"], p["accent"], p["accent2"]
    light = p["mode"] == "light"

    # Base fill
    ctx.set_source_rgb(*bg0)
    ctx.paint()

    # Soft atmospheric radial glow behind the visual focal region
    gx, gy = W * glow_center[0], H * glow_center[1]
    pat = cairo.RadialGradient(gx, gy, 10.0, gx, gy, W * 0.62)
    if light:
        pat.add_color_stop_rgba(0.0, *ac, glow_strength * 0.55)
        pat.add_color_stop_rgba(0.55, *ac2, glow_strength * 0.20)
        pat.add_color_stop_rgba(1.0, *bg0, 0.0)
    else:
        pat.add_color_stop_rgba(0.0, *ac, glow_strength)
        pat.add_color_stop_rgba(0.42, *ac2, glow_strength * 0.40)
        pat.add_color_stop_rgba(1.0, *bg0, 0.0)
    ctx.set_source(pat)
    ctx.paint()

    # Gentle outer vignette (keeps dark edges deep and frames light paper softly)
    vig = cairo.RadialGradient(W * 0.5, H * 0.5, W * 0.25, W * 0.5, H * 0.5, W * 0.72)
    if light:
        vig.add_color_stop_rgba(0.0, *bg0, 0.0)
        vig.add_color_stop_rgba(1.0, *p["bg2"], 0.42)
    else:
        vig.add_color_stop_rgba(0.0, 0.0, 0.0, 0.0, 0.0)
        vig.add_color_stop_rgba(1.0, 0.0, 0.0, 0.0, 0.38)
    ctx.set_source(vig)
    ctx.paint()


def _editorial_frame(ctx, W, H, p, index_code, title_right=""):
    """Delicate Swiss-editorial corner hairlines & tiny monospace metadata."""
    pad = 72.0
    tick = 22.0
    c = p["fg3"]
    alpha = 0.42 if p["mode"] == "light" else 0.32

    ctx.save()
    ctx.set_source_rgba(*c, alpha)
    ctx.set_line_width(1.2)

    # Four subtle corner registration marks
    for x, y, dx, dy in (
        (pad, pad, 1, 1),
        (W - pad, pad, -1, 1),
        (pad, H - pad, 1, -1),
        (W - pad, H - pad, -1, -1),
    ):
        ctx.move_to(x, y + dy * tick)
        ctx.line_to(x, y)
        ctx.line_to(x + dx * tick, y)
        ctx.stroke()

    # Tiny top-left / top-right index labels
    ctx.select_font_face("Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(18.0)
    ctx.set_source_rgba(*p["fg2"], 0.58)
    if index_code:
        ctx.move_to(pad + 34.0, pad + 14.0)
        ctx.show_text(index_code)
    if title_right:
        ext = ctx.text_extents(title_right)
        ctx.move_to(W - pad - 34.0 - ext.width, pad + 14.0)
        ctx.show_text(title_right)
    ctx.restore()


def _draw_formula_block(ctx, W, H, p, caption, equations, pos="bl", eq_size=56.0):
    """Render an understated editorial formula block: small tracked caption + rule + math."""
    pad_x = 112.0
    pad_y = 116.0
    fg, ac, fg2 = p["fg0"], p["accent"], p["fg2"]
    light = p["mode"] == "light"

    # Build math boxes first so we know exact total size
    boxes = [mt.build(ctx, eq, eq_size, fg, ac) for eq in equations]
    line_gap = eq_size * 0.42
    math_h = sum(b.a + b.d for b in boxes) + line_gap * max(0, len(boxes) - 1)
    math_w = max(b.w for b in boxes)

    cap_h = 26.0
    rule_gap = 24.0
    total_h = cap_h + rule_gap + math_h

    if pos == "bl":
        x0 = pad_x
        y0 = H - pad_y - total_h
    elif pos == "tl":
        x0 = pad_x
        y0 = pad_y + 38.0
    elif pos == "br":
        x0 = W - pad_x - max(math_w, 340.0)
        y0 = H - pad_y - total_h
    elif pos == "bc":
        x0 = (W - math_w) / 2.0
        y0 = H - pad_y - total_h + 10.0
    else:
        x0 = pad_x
        y0 = H - pad_y - total_h

    ctx.save()
    # Soft local scrim behind formula so intricate background art never harms legibility
    scrim_r = max(math_w, 420.0) * 0.85
    cx = x0 + math_w * 0.45
    cy = y0 + total_h * 0.55
    scrim = cairo.RadialGradient(cx, cy, 20.0, cx, cy, scrim_r)
    scrim.add_color_stop_rgba(0.0, *p["bg0"], 0.80 if light else 0.74)
    scrim.add_color_stop_rgba(0.65, *p["bg0"], 0.35)
    scrim.add_color_stop_rgba(1.0, *p["bg0"], 0.0)
    ctx.set_source(scrim)
    ctx.rectangle(0, 0, W, H)
    ctx.fill()

    # Small uppercase tracked caption
    tracked = "  ".join(caption.upper())
    ctx.select_font_face("Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(16.0)
    ctx.set_source_rgba(*ac, 0.92)
    cap_x = x0 if pos != "bc" else (W - ctx.text_extents(tracked).width) / 2.0
    ctx.move_to(cap_x, y0 + 14.0)
    ctx.show_text(tracked)

    # Thin accent hairline rule
    rule_y = y0 + cap_h + 6.0
    rule_w = min(max(math_w * 0.45, 110.0), 220.0)
    rx = x0 if pos != "bc" else (W - rule_w) / 2.0
    ctx.set_source_rgba(*fg2, 0.38)
    ctx.set_line_width(1.3)
    ctx.move_to(rx, rule_y)
    ctx.line_to(rx + rule_w, rule_y)
    ctx.stroke()

    # Equations
    cur_y = rule_y + rule_gap
    for b in boxes:
        bx = x0 if pos != "bc" else (W - b.w) / 2.0
        b.draw(ctx, bx, cur_y + b.a)
        cur_y += b.a + b.d + line_gap
    ctx.restore()


def _stroke_glow_path(ctx, pts, color, width, alpha=0.9, glow=True, light=False):
    if len(pts) < 2:
        return
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)

    def trace():
        ctx.new_path()
        ctx.move_to(*pts[0])
        for x, y in pts[1:]:
            ctx.line_to(x, y)

    if glow and not light:
        for mult, a in ((5.0, 0.07), (2.4, 0.16)):
            trace()
            ctx.set_source_rgba(*color, alpha * a)
            ctx.set_line_width(width * mult)
            ctx.stroke()
    trace()
    ctx.set_source_rgba(*color, alpha)
    ctx.set_line_width(width)
    ctx.stroke()


# ============================================================================
# 1. VESPER — Lorenz Strange Attractor (face-on luminous butterfly wings)
# ============================================================================
@poster("lorenz-attractor")
def lorenz_attractor(ctx, W, H, p):
    _fill_backdrop(ctx, W, H, p, glow_center=(0.58, 0.46), glow_strength=0.15)

    sigma, rho, beta = 10.0, 28.0, 8.0 / 3.0
    dt = 0.005

    def deriv(px, py, pz):
        return (sigma * (py - px), px * (rho - pz) - py, px * py - beta * pz)

    def integrate(x0, y0, z0, warmup, steps):
        x, y, z = x0, y0, z0
        for _ in range(warmup):
            k1 = deriv(x, y, z)
            k2 = deriv(x + 0.5*dt*k1[0], y + 0.5*dt*k1[1], z + 0.5*dt*k1[2])
            k3 = deriv(x + 0.5*dt*k2[0], y + 0.5*dt*k2[1], z + 0.5*dt*k2[2])
            k4 = deriv(x + dt*k3[0], y + dt*k3[1], z + dt*k3[2])
            x += dt * (k1[0] + 2*k2[0] + 2*k3[0] + k4[0]) / 6.0
            y += dt * (k1[1] + 2*k2[1] + 2*k3[1] + k4[1]) / 6.0
            z += dt * (k1[2] + 2*k2[2] + 2*k3[2] + k4[2]) / 6.0
        pts = []
        for _ in range(steps):
            k1 = deriv(x, y, z)
            k2 = deriv(x + 0.5*dt*k1[0], y + 0.5*dt*k1[1], z + 0.5*dt*k1[2])
            k3 = deriv(x + 0.5*dt*k2[0], y + 0.5*dt*k2[1], z + 0.5*dt*k2[2])
            k4 = deriv(x + dt*k3[0], y + dt*k3[1], z + dt*k3[2])
            x += dt * (k1[0] + 2*k2[0] + 2*k3[0] + k4[0]) / 6.0
            y += dt * (k1[1] + 2*k2[1] + 2*k3[1] + k4[1]) / 6.0
            z += dt * (k1[2] + 2*k2[2] + 2*k3[2] + k4[2]) / 6.0
            pts.append((x, y, z))
        return pts

    # Two nearby initial conditions — iconic butterfly sensitivity
    trails = [
        integrate(0.10, 0.0, 0.0, 900, 9500),
        integrate(0.104, 0.02, 0.0, 900, 7500),
    ]

    # View face-on to the x ≈ y butterfly plane (azimuth = -40 deg, gentle 13 deg tilt)
    az = math.radians(-40.0)
    el = math.radians(13.0)
    caz, saz = math.cos(az), math.sin(az)
    cel, sel = math.cos(el), math.sin(el)

    def project_raw(px, py, pz):
        # Rotate around z so wings spread cleanly horizontally
        u = px * caz - py * saz
        v = px * saz + py * caz
        w = pz - 25.0
        # Slight elevation pitch
        sy = -(w * cel - v * sel)
        return u, sy

    all_uv = [project_raw(px, py, pz) for tr in trails for (px, py, pz) in tr]
    us = [a[0] for a in all_uv]
    vs = [a[1] for a in all_uv]
    umin, umax = min(us), max(us)
    vmin, vmax = min(vs), max(vs)

    # Fit cleanly with generous margin in the upper-right / center region
    box_w = W * 0.66
    box_h = H * 0.72
    scale = min(box_w / (umax - umin), box_h / (vmax - vmin))
    cx = W * 0.57
    cy = H * 0.47
    umid = 0.5 * (umin + umax)
    vmid = 0.5 * (vmin + vmax)

    def to_screen(px, py, pz):
        u, v = project_raw(px, py, pz)
        sx = cx + (u - umid) * scale
        sy = cy + (v - vmid) * scale
        t = (u - umin) / max(1e-6, umax - umin)
        return sx, sy, t

    ac, ac2, fg0 = p["accent"], p["accent2"], p["fg0"]
    light = p["mode"] == "light"

    # Subtle phase-space coordinate axes + unstable equilibrium foci C+ / C-
    ctx.set_source_rgba(*p["fg3"], 0.24 if light else 0.16)
    ctx.set_line_width(1.0)
    ctx.set_dash([5.0, 9.0])
    ctx.move_to(cx, H * 0.10); ctx.line_to(cx, H * 0.86); ctx.stroke()
    ctx.move_to(W * 0.22, cy); ctx.line_to(W * 0.92, cy); ctx.stroke()
    ctx.set_dash([])

    eq_xy = math.sqrt(beta * (rho - 1.0))
    for sgn, col in ((-1.0, ac), (1.0, ac2)):
        ex, ey, _ = to_screen(sgn * eq_xy, sgn * eq_xy, rho - 1.0)
        glow = cairo.RadialGradient(ex, ey, 2.0, ex, ey, 145.0 if light else 160.0)
        glow.add_color_stop_rgba(0.0, *col, 0.11 if light else 0.16)
        glow.add_color_stop_rgba(1.0, *col, 0.0)
        ctx.set_source(glow)
        ctx.arc(ex, ey, 160.0, 0, 2 * math.pi); ctx.fill()

        ctx.set_source_rgba(*col, 0.58 if light else 0.45)
        ctx.set_line_width(1.1)
        ctx.arc(ex, ey, 14.0, 0, 2 * math.pi); ctx.stroke()
        ctx.move_to(ex - 22.0, ey); ctx.line_to(ex + 22.0, ey); ctx.stroke()
        ctx.move_to(ex, ey - 22.0); ctx.line_to(ex, ey + 22.0); ctx.stroke()

    # Three-stop colour glide: accent wing -> soft fg0 saddle -> accent2 wing
    def wing_col(t):
        if t < 0.5:
            return _mix(ac, _mix(ac, fg0, 0.35 if light else 0.45), t * 2.0)
        return _mix(_mix(ac2, fg0, 0.28 if light else 0.35), ac2, (t - 0.5) * 2.0)

    chunk = 24
    for tr_idx, tr in enumerate(trails):
        proj = [to_screen(px, py, pz) for (px, py, pz) in tr]
        if light:
            passes = ((2.6, 0.14), (1.35, 0.64)) if tr_idx == 0 else ((1.05, 0.38),)
        else:
            passes = ((8.0, 0.032), (3.4, 0.095), (1.30, 0.46)) if tr_idx == 0 else ((2.6, 0.06), (1.0, 0.26))
        for pass_w, pass_a in passes:
            ctx.set_line_width(pass_w)
            ctx.set_line_cap(cairo.LINE_CAP_ROUND)
            for i in range(0, len(proj) - chunk, chunk):
                seg = proj[i : i + chunk + 1]
                col = wing_col(seg[chunk // 2][2])
                ctx.set_source_rgba(*col, pass_a)
                ctx.move_to(seg[0][0], seg[0][1])
                for sx, sy, _ in seg[1:]:
                    ctx.line_to(sx, sy)
                ctx.stroke()

    _editorial_frame(ctx, W, H, p, "01 / CHAOS", p.get("name", ""))
    _draw_formula_block(
        ctx, W, H, p,
        "Lorenz Strange Attractor",
        [
            r"\frac{dx}{dt} = \a{\sigma}(y - x),\quad \frac{dy}{dt} = x(\a{\rho} - z) - y",
            r"\frac{dz}{dt} = xy - \a{\beta}z",
        ],
        pos="bl",
        eq_size=46.0,
    )


# ============================================================================
# 2. RISTRETTO — Planck Blackbody Radiation Spectrum (layered warm thermal glow)
# ============================================================================
@poster("planck-blackbody")
def planck_blackbody(ctx, W, H, p):
    _fill_backdrop(ctx, W, H, p, glow_center=(0.50, 0.52), glow_strength=0.14)

    # Coordinate frame for spectrum: wavelength 140nm .. 2550nm
    x0, x1 = W * 0.12, W * 0.90
    y_base = H * 0.72
    y_top = H * 0.16

    c2 = 14388.0  # um * K
    lams = np.linspace(0.14, 2.55, 520)

    def lam_to_x(lam):
        return x0 + (lam - lams[0]) / (lams[-1] - lams[0]) * (x1 - x0)

    # Subtle vertical wavelength gridlines
    ctx.set_source_rgba(*p["fg3"], 0.18)
    ctx.set_line_width(1.0)
    for wl_mark in (0.5, 1.0, 1.5, 2.0, 2.5):
        gx = lam_to_x(wl_mark)
        ctx.move_to(gx, y_top); ctx.line_to(gx, y_base); ctx.stroke()

    temps = [3200, 3800, 4400, 5000, 5600, 6200]
    colors = [
        p["fg3"],
        p["red"],
        p["accent"],
        _mix(p["accent"], p["accent2"], 0.45),
        p["accent2"],
        p["fg0"],
    ]

    def planck(lam, T):
        arg = np.clip(c2 / (lam * T), 1e-6, 700.0)
        return (lam ** -5) / np.expm1(arg)

    vmax = planck(lams, temps[-1]).max()

    def to_xy(lam, val):
        return lam_to_x(lam), y_base - (val / vmax) * (y_base - y_top)

    # Subtle visible-light band highlight (380nm - 750nm) clipped cleanly inside the 6200K curve
    vx0, vx1 = lam_to_x(0.38), lam_to_x(0.75)
    top_pts = [to_xy(l, v) for l, v in zip(lams, planck(lams, temps[-1]))]
    ctx.save()
    ctx.new_path()
    ctx.move_to(x0, y_base)
    for sx, sy in top_pts:
        ctx.line_to(sx, sy)
    ctx.line_to(x1, y_base)
    ctx.close_path()
    ctx.clip()

    vis_band = cairo.LinearGradient(vx0, 0, vx1, 0)
    vis_band.add_color_stop_rgba(0.00, *p["magenta"], 0.16)
    vis_band.add_color_stop_rgba(0.32, *p["accent2"], 0.16)
    vis_band.add_color_stop_rgba(0.68, *p["accent"], 0.18)
    vis_band.add_color_stop_rgba(1.00, *p["red"], 0.16)
    ctx.set_source(vis_band)
    ctx.rectangle(vx0, y_top, vx1 - vx0, y_base - y_top)
    ctx.fill()
    ctx.restore()

    # Crisp thin visible spectrum underline bar + subtle tick label
    bar_grad = cairo.LinearGradient(vx0, 0, vx1, 0)
    bar_grad.add_color_stop_rgba(0.00, *p["magenta"], 0.78)
    bar_grad.add_color_stop_rgba(0.35, *p["accent2"], 0.78)
    bar_grad.add_color_stop_rgba(0.70, *p["accent"], 0.82)
    bar_grad.add_color_stop_rgba(1.00, *p["red"], 0.78)
    ctx.set_source(bar_grad)
    ctx.rectangle(vx0, y_base + 5.0, vx1 - vx0, 3.2)
    ctx.fill()

    ctx.select_font_face("Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(14.5)
    ctx.set_source_rgba(*p["fg2"], 0.65)
    ctx.move_to(vx0, y_base + 27.0)
    ctx.show_text("VISIBLE  380–750 nm")

    # Baseline axis
    ctx.set_source_rgba(*p["fg2"], 0.42)
    ctx.set_line_width(1.6)
    ctx.move_to(x0, y_base); ctx.line_to(x1, y_base); ctx.stroke()

    peaks = []
    for idx in reversed(range(len(temps))):
        T = temps[idx]
        col = colors[idx]
        vals = planck(lams, T)
        pts = [to_xy(l, v) for l, v in zip(lams, vals)]
        pk_i = int(np.argmax(vals))
        peaks.append((pts[pk_i][0], pts[pk_i][1], T, col))

        # Translucent vertical gradient fill under each spectral curve
        grad = cairo.LinearGradient(0, y_top, 0, y_base)
        grad.add_color_stop_rgba(0.0, *col, 0.22 if idx >= 3 else 0.16)
        grad.add_color_stop_rgba(1.0, *col, 0.01)
        ctx.new_path()
        ctx.move_to(x0, y_base)
        for sx, sy in pts:
            ctx.line_to(sx, sy)
        ctx.line_to(x1, y_base)
        ctx.close_path()
        ctx.set_source(grad)
        ctx.fill()

        is_hero = idx in (2, 4, 5)
        light = p["mode"] == "light"
        _stroke_glow_path(ctx, pts, col, 3.2 if is_hero else 1.9,
                          alpha=0.92 if is_hero else (0.76 if light else 0.65),
                          glow=(is_hero and not light), light=light)

    # Wien displacement peak locus connecting maxima
    peaks.sort(key=lambda r: r[0])
    wien_lams = np.linspace(0.42, 1.35, 160)
    w_pts = []
    for wl in wien_lams:
        T_w = 2898.0 / wl
        val = planck(wl, T_w)
        if val <= vmax * 1.06:
            w_pts.append(to_xy(wl, val))
    ctx.set_source_rgba(*p["accent2"], 0.72 if p["mode"] == "light" else 0.68)
    ctx.set_line_width(1.8)
    ctx.set_dash([8.0, 8.0])
    ctx.move_to(*w_pts[0])
    for sx, sy in w_pts[1:]:
        ctx.line_to(sx, sy)
    ctx.stroke()
    ctx.set_dash([])

    # Peak dots with soft glow + temperature ticks
    ctx.select_font_face("Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(17.0)
    for px, py, T, col in peaks:
        ctx.set_source_rgba(*col, 0.25)
        ctx.arc(px, py, 11.0, 0, 2 * math.pi); ctx.fill()
        ctx.set_source_rgba(*col, 0.96)
        ctx.arc(px, py, 4.5, 0, 2 * math.pi); ctx.fill()
        if T in (3800, 5000, 6200):
            ctx.set_source_rgba(*p["fg2"], 0.85)
            ctx.move_to(px + 14.0, py - 8.0)
            ctx.show_text(f"{T} K")

    _editorial_frame(ctx, W, H, p, "02 / THERMODYNAMICS", p.get("name", ""))
    _draw_formula_block(
        ctx, W, H, p,
        "Planck Radiation Law",
        [r"B(\lambda, T) = \frac{2hc^2}{\lambda^5}\,\a{\frac{1}{e^{hc/\lambda kT} - 1}}"],
        pos="br",
        eq_size=50.0,
    )


# ============================================================================
# 3. AYU MIRAGE — Two-Source Wave Interference Field (crisp high-res fringes)
# ============================================================================
@poster("wave-interference")
def wave_interference(ctx, W, H, p):
    # High-res analytical 2D interference field (1280x800 -> razor sharp on 2560x1600)
    sw, sh = 1280, 800
    yy, xx = np.mgrid[0:sh, 0:sw].astype(np.float32)
    xn = xx / sw
    yn = yy / sh

    s1 = (0.34, 0.36)
    s2 = (0.34, 0.64)
    aspect = sw / sh
    r1 = np.sqrt(((xn - s1[0]) * aspect) ** 2 + (yn - s1[1]) ** 2) + 1e-4
    r2 = np.sqrt(((xn - s2[0]) * aspect) ** 2 + (yn - s2[1]) ** 2) + 1e-4

    k = 64.0
    w1 = np.sin(k * r1) / (1.0 + 2.3 * r1)
    w2 = np.sin(k * r2) / (1.0 + 2.3 * r2)
    field_val = w1 + w2

    # Soft vignette fade toward edges so background stays dark & serene
    edge_r = np.sqrt(((xn - 0.56) * 1.12) ** 2 + ((yn - 0.49) * 1.24) ** 2)
    mask = np.clip(1.0 - (edge_r / 0.68) ** 2.3, 0.0, 1.0)

    # Slight contrast shaping for crisp luminous crests
    pos_wave = (np.clip(field_val, 0.0, 2.0) ** 1.08) * mask
    neg_wave = (np.clip(-field_val, 0.0, 2.0) ** 1.08) * mask

    bg0 = np.array(p["bg0"], dtype=np.float32)
    ac  = np.array(p["accent"], dtype=np.float32)
    ac2 = np.array(p["accent2"], dtype=np.float32)
    light = p["mode"] == "light"

    w_pos = 0.32 if light else 0.44
    w_neg = 0.26 if light else 0.34
    img = (
        bg0[None, None, :]
        + (ac - bg0)[None, None, :] * (pos_wave[..., None] * w_pos)
        + (ac2 - bg0)[None, None, :] * (neg_wave[..., None] * w_neg)
    )
    img = np.clip(img * 255.0, 0, 255).astype(np.uint8)

    buf = np.empty((sh, sw, 4), dtype=np.uint8)
    buf[..., 0] = img[..., 2]
    buf[..., 1] = img[..., 1]
    buf[..., 2] = img[..., 0]
    buf[..., 3] = 255
    small = cairo.ImageSurface.create_for_data(buf, cairo.FORMAT_ARGB32, sw, sh, sw * 4)

    ctx.save()
    ctx.scale(W / sw, H / sh)
    ctx.set_source_surface(small, 0, 0)
    ctx.get_source().set_filter(cairo.FILTER_BILINEAR)
    ctx.paint()
    ctx.restore()

    # Crisp vector concentric wavefront rings overlaid
    p1 = (W * s1[0], H * s1[1])
    p2 = (W * s2[0], H * s2[1])
    for sx, sy in (p1, p2):
        for r in range(55, 760, 72):
            a = max(0.0, (0.34 if light else 0.24) * (1.0 - r / 800.0))
            ctx.set_source_rgba(*p["accent2"], a)
            ctx.set_line_width(1.15)
            ctx.arc(sx, sy, r, -math.pi * 0.48, math.pi * 0.48)
            ctx.stroke()
        ctx.set_source_rgba(*p["accent"], 0.24)
        ctx.arc(sx, sy, 20.0, 0, 2 * math.pi); ctx.fill()
        ctx.set_source_rgba(*p["accent"], 0.96)
        ctx.arc(sx, sy, 5.5, 0, 2 * math.pi); ctx.fill()

    # Slit barrier vertical line with aperture end-caps
    ctx.set_source_rgba(*p["fg2"], 0.55 if light else 0.42)
    ctx.set_line_width(2.2)
    gap = 26.0
    for y_a, y_b in ((H * 0.14, p1[1] - gap), (p1[1] + gap, p2[1] - gap), (p2[1] + gap, H * 0.86)):
        ctx.move_to(p1[0], y_a); ctx.line_to(p1[0], y_b); ctx.stroke()

    # Far-field intensity profile curve on the right edge with soft accent fill
    x_scr = W * 0.87
    ctx.set_source_rgba(*p["fg3"], 0.42 if light else 0.32)
    ctx.set_line_width(1.2)
    ctx.move_to(x_scr, H * 0.15); ctx.line_to(x_scr, H * 0.85); ctx.stroke()
    prof = []
    for i in range(320):
        u = (i / 319.0 - 0.5) * 2.0
        env = math.exp(-2.1 * u * u)
        intensity = env * (math.cos(7.5 * u) ** 2)
        prof.append((x_scr - intensity * 135.0, H * 0.50 + u * H * 0.34))

    fill_grad = cairo.LinearGradient(x_scr - 140.0, 0, x_scr, 0)
    fill_grad.add_color_stop_rgba(0.0, *p["accent"], 0.22)
    fill_grad.add_color_stop_rgba(1.0, *p["accent"], 0.02)
    ctx.new_path()
    ctx.move_to(x_scr, prof[0][1])
    for sx, sy in prof:
        ctx.line_to(sx, sy)
    ctx.line_to(x_scr, prof[-1][1])
    ctx.close_path()
    ctx.set_source(fill_grad)
    ctx.fill()

    _stroke_glow_path(ctx, prof, p["accent"], 2.8, alpha=0.95, glow=not light, light=light)

    _editorial_frame(ctx, W, H, p, "03 / OPTICS", p.get("name", ""))
    _draw_formula_block(
        ctx, W, H, p,
        "Double-Slit Interference",
        [r"I(\theta) = I_0\,\a{\cos^2\p{\frac{\pi d\sin\,\theta}{\lambda}}}"],
        pos="bl",
        eq_size=50.0,
    )


# ============================================================================
# 4. SOLARIZED OSAKA — Bioluminescent Vortex Streamfunction Contours
# ============================================================================
def _marching_squares_segments(grid, level, x_coords, y_coords):
    """Extract exact contour line segments from a 2D scalar field via marching squares."""
    # Vectorized cell classification
    ny, nx = grid.shape
    v00 = grid[:-1, :-1]
    v10 = grid[:-1, 1:]
    v11 = grid[1:, 1:]
    v01 = grid[1:, :-1]

    b0 = (v00 >= level).astype(np.uint8)
    b1 = (v10 >= level).astype(np.uint8)
    b2 = (v11 >= level).astype(np.uint8)
    b3 = (v01 >= level).astype(np.uint8)
    code = b0 | (b1 << 1) | (b2 << 2) | (b3 << 3)

    # Active cells where contour crosses
    ys, xs = np.nonzero((code != 0) & (code != 15))
    if len(xs) == 0:
        return []

    # Edge table: 0=top(00-10), 1=right(10-11), 2=bottom(01-11), 3=left(00-01)
    edge_pairs = {
        1: ((3, 0),),
        2: ((0, 1),),
        3: ((3, 1),),
        4: ((1, 2),),
        5: ((3, 0), (1, 2)),
        6: ((0, 2),),
        7: ((3, 2),),
        8: ((2, 3),),
        9: ((0, 2),),
        10: ((0, 1), (2, 3)),
        11: ((1, 2),),
        12: ((3, 1),),
        13: ((0, 1),),
        14: ((3, 0),),
    }

    segs = []
    for j, i in zip(ys.tolist(), xs.tolist()):
        c = int(code[j, i])
        a00 = float(v00[j, i])
        a10 = float(v10[j, i])
        a11 = float(v11[j, i])
        a01 = float(v01[j, i])
        xL, xR = float(x_coords[i]), float(x_coords[i + 1])
        yT, yB = float(y_coords[j]), float(y_coords[j + 1])

        def edge_pt(e):
            if e == 0:
                t = (level - a00) / (a10 - a00 + 1e-12)
                return (xL + t * (xR - xL), yT)
            if e == 1:
                t = (level - a10) / (a11 - a10 + 1e-12)
                return (xR, yT + t * (yB - yT))
            if e == 2:
                t = (level - a01) / (a11 - a01 + 1e-12)
                return (xL + t * (xR - xL), yB)
            t = (level - a00) / (a01 - a00 + 1e-12)
            return (xL, yT + t * (yB - yT))

        for e1, e2 in edge_pairs[c]:
            segs.append((edge_pt(e1), edge_pt(e2)))
    return segs


@poster("vortex-streamlines")
def vortex_streamlines(ctx, W, H, p):
    _fill_backdrop(ctx, W, H, p, glow_center=(0.56, 0.46), glow_strength=0.14)

    # Analytical 2D streamfunction: gentle diagonal stream + strong counter-rotating
    # vortex pair + third subtle satellite eddy (produces unbroken, full-bleed fluid flow)
    gx, gy = 260, 164
    x_px = np.linspace(-30.0, W + 30.0, gx)
    y_px = np.linspace(-30.0, H + 30.0, gy)
    X_px, Y_px = np.meshgrid(x_px, y_px)

    # Normalized scene coordinates
    xn = (X_px - W * 0.54) / (H * 0.80)
    yn = (H * 0.48 - Y_px) / (H * 0.80)

    vortices = [
        (-0.34, -0.18, +1.55, 0.022),  # lower-left warm/cyan counter-clockwise eddy
        (+0.38, +0.20, -1.65, 0.022),  # upper-right dominant clockwise eddy
        (+0.18, -0.36, -0.58, 0.028),  # lower-right companion eddy
    ]

    # Streamfunction psi(x, y)
    psi = 0.52 * yn - 0.14 * xn
    vx_f = np.full_like(xn, 0.52)
    vy_f = np.full_like(yn, 0.14)
    for vx, vy, gam, rc2 in vortices:
        dx = xn - vx
        dy = yn - vy
        r2 = dx * dx + dy * dy + rc2
        psi -= (gam / (4.0 * math.pi)) * np.log(r2)
        vx_f += -(gam / (2.0 * math.pi)) * dy / r2
        vy_f += +(gam / (2.0 * math.pi)) * dx / r2

    speed = np.hypot(vx_f, vy_f)

    # Subtle bioluminescent ocean-current luminance wash underneath (keeps lum low & deep)
    sp_norm = np.clip((speed - 0.45) / 2.2, 0.0, 1.0) ** 1.35
    bg0 = np.array(p["bg0"], dtype=np.float32)
    ac = np.array(p["accent"], dtype=np.float32)
    ac2 = np.array(p["accent2"], dtype=np.float32)
    yel = np.array(p["yellow"], dtype=np.float32)

    # Soft vignette on the wash
    light = p["mode"] == "light"
    vr = np.sqrt(((X_px / W - 0.55) * 1.15) ** 2 + ((Y_px / H - 0.48) * 1.2) ** 2)
    vmask = np.clip(1.0 - (vr / 0.72) ** 2.2, 0.0, 1.0)
    wash = (sp_norm * vmask)[..., None]

    w1 = 0.16 if light else 0.24
    w2 = 0.12 if light else 0.18
    img = bg0[None, None, :] + (ac2 - bg0)[None, None, :] * (wash * w1) + (ac - bg0)[None, None, :] * ((wash ** 2) * w2)
    img = np.clip(img * 255.0, 0, 255).astype(np.uint8)
    buf = np.empty((gy, gx, 4), dtype=np.uint8)
    buf[..., 0] = img[..., 2]
    buf[..., 1] = img[..., 1]
    buf[..., 2] = img[..., 0]
    buf[..., 3] = 255
    wash_surf = cairo.ImageSurface.create_for_data(buf, cairo.FORMAT_ARGB32, gx, gy, gx * 4)

    ctx.save()
    ctx.scale(W / gx, H / gy)
    ctx.set_source_surface(wash_surf, 0, 0)
    ctx.get_source().set_filter(cairo.FILTER_BILINEAR)
    ctx.paint()
    ctx.restore()

    # Exact unbroken streamlines via marching squares across 46 carefully spaced psi levels
    pmin, pmax = float(np.percentile(psi, 2.0)), float(np.percentile(psi, 98.0))
    levels = np.linspace(pmin, pmax, 46).tolist()
    # Add tighter inner vortex eye contours near the extrema
    p_lo, p_hi = float(psi.min()), float(psi.max())
    levels += np.linspace(p_lo + 0.025, pmin, 7, endpoint=False).tolist()
    levels += np.linspace(pmax, p_hi - 0.025, 7, endpoint=False).tolist()
    levels.sort()

    def sample_speed(px, py):
        fi = max(0, min(gx - 1, int((px + 30.0) / (W + 60.0) * (gx - 1))))
        fj = max(0, min(gy - 1, int((py + 30.0) / (H + 60.0) * (gy - 1))))
        return float(speed[fj, fi])

    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for idx, lv in enumerate(levels):
        segs = _marching_squares_segments(psi, lv, x_px, y_px)
        if not segs:
            continue
        mid_sp = sum(sample_speed(0.5 * (a[0] + b[0]), 0.5 * (a[1] + b[1])) for a, b in segs[::max(1, len(segs)//25)]) / max(1, len(segs[::max(1, len(segs)//25)]))
        t = max(0.0, min(1.0, (mid_sp - 0.52) / 1.45))
        is_major = (idx % 3 == 0) or (t > 0.55)

        if t > 0.72:
            col = _mix(p["accent"], p["yellow"] if not light else p["red"], (t - 0.72) / 0.28 * 0.55)
        else:
            col = _mix(p["accent2"], p["accent"], min(1.0, t / 0.72))

        # Soft bioluminescent halo pass on dark themes
        if is_major and not light:
            ctx.new_path()
            for a, b in segs:
                ctx.move_to(*a); ctx.line_to(*b)
            ctx.set_source_rgba(*col, 0.14 + 0.10 * t)
            ctx.set_line_width(5.2 if t > 0.55 else 3.6)
            ctx.stroke()

        # Crisp core streamline
        ctx.new_path()
        for a, b in segs:
            ctx.move_to(*a); ctx.line_to(*b)
        ctx.set_source_rgba(*col, (0.76 + 0.20 * t) if is_major else (0.38 + 0.28 * t))
        ctx.set_line_width((2.1 + 0.8 * t) if is_major else 1.15)
        ctx.stroke()

    # Luminous vortex core eyes
    for vx, vy, gam, _ in vortices[:2]:
        px = W * 0.54 + vx * H * 0.80
        py = H * 0.48 - vy * H * 0.80
        eye_col = p["accent"] if gam < 0 else p["accent2"]
        if light:
            core = cairo.RadialGradient(px, py, 2.0, px, py, 75.0)
            core.add_color_stop_rgba(0.0, *eye_col, 0.28)
            core.add_color_stop_rgba(1.0, *eye_col, 0.0)
            ctx.set_source(core)
            ctx.arc(px, py, 75.0, 0, 2 * math.pi); ctx.fill()
            ctx.set_source_rgba(*eye_col, 0.75)
            ctx.set_line_width(1.6)
            ctx.arc(px, py, 11.0, 0, 2 * math.pi); ctx.stroke()
            ctx.set_source_rgba(*p["fg0"], 0.90)
            ctx.arc(px, py, 4.2, 0, 2 * math.pi); ctx.fill()
        else:
            core = cairo.RadialGradient(px, py, 2.0, px, py, 95.0)
            core.add_color_stop_rgba(0.0, *p["fg0"], 0.55)
            core.add_color_stop_rgba(0.22, *eye_col, 0.36)
            core.add_color_stop_rgba(1.0, *eye_col, 0.0)
            ctx.set_source(core)
            ctx.arc(px, py, 95.0, 0, 2 * math.pi); ctx.fill()
            ctx.set_source_rgba(*p["fg0"], 0.85)
            ctx.arc(px, py, 4.2, 0, 2 * math.pi); ctx.fill()

    _editorial_frame(ctx, W, H, p, "04 / FLUID DYNAMICS", p.get("name", ""))
    _draw_formula_block(
        ctx, W, H, p,
        "Vorticity Transport",
        [r"\frac{D\omega}{Dt} = (\omega \cdot \nabla)u + \a{\nu\nabla^2\omega}"],
        pos="bl",
        eq_size=50.0,
    )


# ============================================================================
# 5. MATTE BLACK — Schwarzschild Gravity Well + Lensed Geodesic Rays
# ============================================================================
@poster("schwarzschild-well")
def schwarzschild_well(ctx, W, H, p):
    _fill_backdrop(ctx, W, H, p, glow_center=(0.56, 0.45), glow_strength=0.13)

    cx, cy = W * 0.56, H * 0.33
    tilt = 0.40
    rs = 0.92
    r_max = 7.8
    scale = 172.0

    def proj(r, theta):
        z = -2.15 * math.sqrt(max(0.0, rs * (r - rs)))
        x3 = r * math.cos(theta)
        y3 = r * math.sin(theta)
        depth = (2.15 * math.sqrt(rs * (r_max - rs)) + z) * 0.72
        return (cx + x3 * scale, cy + y3 * scale * tilt + depth * scale * 0.58)

    ac, ac2, fg3, fg2 = p["accent"], p["accent2"], p["fg3"], p["fg2"]
    light = p["mode"] == "light"

    # Ambient glow around the throat of the gravity well
    _, ty = proj(rs, math.pi / 2)
    halo = cairo.RadialGradient(cx, ty - 25.0, 18.0, cx, ty - 25.0, 480.0)
    halo.add_color_stop_rgba(0.0, *ac, 0.18 if light else 0.28)
    halo.add_color_stop_rgba(0.38, *ac2, 0.08 if light else 0.11)
    halo.add_color_stop_rgba(1.0, *p["bg0"], 0.0)
    ctx.set_source(halo)
    ctx.paint()

    # Radial meridian geodesics plunging into the event horizon
    n_rad = 40
    for j in range(n_rad):
        th = 2.0 * math.pi * j / n_rad
        pts = [proj(rs + ((r_max - rs) * (i / 76.0) ** 1.48), th) for i in range(77)]
        ctx.set_line_width(1.2)
        for k in range(len(pts) - 1):
            frac = k / 76.0
            col = _mix(ac, fg3, min(1.0, frac * 1.35))
            alpha = max(0.04 if light else 0.025, (0.76 if light else 0.66) * (1.0 - frac) ** 1.05)
            ctx.set_source_rgba(*col, alpha)
            ctx.move_to(*pts[k]); ctx.line_to(*pts[k + 1]); ctx.stroke()

    # Concentric azimuthal rings (tightening near the photon sphere & event horizon)
    radii = [rs * (1.0 + 0.032 * (i ** 1.72)) for i in range(22)]
    for idx, r in enumerate(radii):
        if r > r_max:
            break
        pts = [proj(r, 2.0 * math.pi * k / 180.0) for k in range(181)]
        t = idx / 21.0
        if idx == 0:
            _stroke_glow_path(ctx, pts, ac2, 3.6, alpha=0.98, glow=not light, light=light)
        elif idx <= 3:
            _stroke_glow_path(ctx, pts, ac, 2.1, alpha=0.84 - idx * 0.14, glow=not light, light=light)
        else:
            col = _mix(ac, fg2, min(1.0, t * 1.45))
            alpha = max(0.07 if light else 0.05, (0.64 if light else 0.54) * (1.0 - t) ** 1.15)
            _stroke_glow_path(ctx, pts, col, 1.15, alpha=alpha, glow=False, light=light)

    # Photon-sphere highlight ring at r = 1.5 * rs
    ps_pts = [proj(1.5 * rs, 2.0 * math.pi * k / 180.0) for k in range(181)]
    ps_col = ac2 if light else p["yellow"]
    _stroke_glow_path(ctx, ps_pts, ps_col, 2.0 if light else 1.8, alpha=0.78 if light else 0.65, glow=not light, light=light)

    # 2 sweeping orbital/lensed null geodesic arcs spiraling down the curved funnel
    for r_peri, span, th0, peak_a in ((1.62 * rs, 2.35, -0.35, 0.86), (2.25 * rs, 1.95, -0.60, 0.52)):
        e_ecc = 1.28 if r_peri < 2.0 else 1.55
        p_orb = r_peri * (1.0 + e_ecc)
        pts = []
        for k in range(180):
            phi = (k / 179.0 - 0.5) * 2.0 * span
            denom = 1.0 + e_ecc * math.cos(phi)
            if denom <= 0.14:
                continue
            r_val = p_orb / denom
            if r_val > r_max * 0.96 or r_val < rs * 1.04:
                continue
            pts.append(proj(r_val, th0 + phi))
        n_p = len(pts)
        for k in range(n_p - 1):
            env = math.sin(math.pi * k / max(1, n_p - 1)) ** 0.85
            col = _mix(ac, p["fg0"], 0.55 * env)
            ctx.set_line_width(2.2 if peak_a > 0.6 else 1.45)
            ctx.set_source_rgba(*col, peak_a * env)
            ctx.move_to(*pts[k]); ctx.line_to(*pts[k + 1]); ctx.stroke()

    # Event horizon core disc (pure dark bg0 on dark themes, deep ink fg0 on light paper)
    horizon_pts = [proj(rs, 2.0 * math.pi * k / 120.0) for k in range(120)]
    ctx.new_path()
    ctx.move_to(*horizon_pts[0])
    for px, py in horizon_pts[1:]:
        ctx.line_to(px, py)
    ctx.close_path()
    if light:
        ctx.set_source_rgb(*_mix(p["fg0"], (0.04, 0.04, 0.06), 0.35))
    else:
        ctx.set_source_rgb(*p["bg0"])
    ctx.fill()
    _stroke_glow_path(ctx, horizon_pts + [horizon_pts[0]], ac, 3.2, alpha=0.96, glow=not light, light=light)

    _editorial_frame(ctx, W, H, p, "05 / RELATIVITY", p.get("name", ""))
    _draw_formula_block(
        ctx, W, H, p,
        "Schwarzschild Metric",
        [r"r_s = \a{\frac{2GM}{c^2}}"],
        pos="bl",
        eq_size=58.0,
    )


# ============================================================================
# 6. ROSE PINE DAWN (light) — Maurer Rose Architectural Stationery Art
# ============================================================================
@poster("maurer-rose")
def maurer_rose(ctx, W, H, p):
    light = p["mode"] == "light"
    _fill_backdrop(ctx, W, H, p, glow_center=(0.60, 0.48), glow_strength=0.11 if light else 0.14)

    cx, cy = W * 0.60, H * 0.48
    R = H * 0.37
    ac, ac2, fg3, org, red = p["accent"], p["accent2"], p["fg3"], p["orange"], p["red"]

    # Delicate polar compass rings, spokes, and architectural degree ticks
    ctx.set_line_width(1.0)
    for frac in (0.25, 0.50, 0.75, 1.0, 1.12):
        ctx.set_source_rgba(*fg3, (0.28 if light else 0.22) if frac <= 1.0 else (0.22 if light else 0.16))
        ctx.arc(cx, cy, R * frac, 0, 2 * math.pi)
        ctx.stroke()

    for deg in range(0, 360, 5):
        rad = math.radians(deg)
        major = (deg % 30 == 0)
        r_in = R * (1.0 if major else 1.085)
        r_out = R * (1.155 if major else 1.12)
        ctx.set_source_rgba(*fg3, (0.34 if light else 0.24) if major else (0.18 if light else 0.14))
        ctx.set_line_width(1.15 if major else 0.8)
        if major:
            ctx.move_to(cx, cy)
        else:
            ctx.move_to(cx + r_in * math.cos(rad), cy + r_in * math.sin(rad))
        ctx.line_to(cx + r_out * math.cos(rad), cy + r_out * math.sin(rad))
        ctx.stroke()

    # Maurer Rose chord web (n=6, d=71 degrees) with gentle accent2 <-> red colour glide
    n, d = 6, 71
    web = []
    for i in range(361):
        k = math.radians(i * d)
        r = R * math.sin(n * k)
        web.append((cx + r * math.cos(k), cy + r * math.sin(k)))
    ctx.set_line_width(1.15 if light else 1.0)
    for i in range(len(web) - 1):
        t = 0.5 + 0.5 * math.sin(2.0 * math.pi * i / 360.0)
        col = _mix(ac2, red, t * 0.48)
        ctx.set_source_rgba(*col, 0.38 if light else 0.30)
        ctx.move_to(*web[i])
        ctx.line_to(*web[i + 1])
        ctx.stroke()

    # Secondary offset delicate rose
    petal2 = []
    for i in range(721):
        th = math.radians(i * 0.5)
        r = R * 0.85 * math.sin(n * th + 0.26)
        petal2.append((cx + r * math.cos(th), cy + r * math.sin(th)))
    _stroke_glow_path(ctx, petal2, org, 2.0, alpha=0.62 if light else 0.58, glow=not light, light=light)

    # Primary crisp Rhodonea petals in ACCENT
    petal = []
    for i in range(721):
        th = math.radians(i * 0.5)
        r = R * math.sin(n * th)
        petal.append((cx + r * math.cos(th), cy + r * math.sin(th)))
    _stroke_glow_path(ctx, petal, ac, 3.2, alpha=0.94, glow=not light, light=light)

    # Centre jewel dot
    ctx.set_source_rgba(*ac, 0.22)
    ctx.arc(cx, cy, 14.0, 0, 2 * math.pi); ctx.fill()
    ctx.set_source_rgb(*ac)
    ctx.arc(cx, cy, 5.5, 0, 2 * math.pi); ctx.fill()

    _editorial_frame(ctx, W, H, p, "06 / POLAR GEOMETRY", p.get("name", ""))
    _draw_formula_block(
        ctx, W, H, p,
        "Maurer Rhodonea",
        [r"r(\theta) = a\a{\sin(k\theta)}"],
        pos="bl",
        eq_size=54.0,
    )


# ============================================================================
# 7. CATPPUCCIN LATTE (light) — Fourier Epicycles & Harmonic Ribbon Rosette
# ============================================================================
@poster("fourier-harmonics")
def fourier_harmonics(ctx, W, H, p):
    light = p["mode"] == "light"
    _fill_backdrop(ctx, W, H, p, glow_center=(0.56, 0.46), glow_strength=0.10 if light else 0.14)

    cx, cy = W * 0.55, H * 0.46
    R_unit = H * 0.215
    ac, ac2, fg3, fg2 = p["accent"], p["accent2"], p["fg3"], p["fg2"]

    # 4-term Fourier epicycle: z(t) = sum_k r_k * exp(i * (freq_k * t + phase_k))
    terms = [
        (1.00, +1.0, 0.0),
        (0.46, -4.0, 0.35),
        (0.24, +6.0, 0.90),
        (0.11, -9.0, 1.40),
    ]

    ts = np.linspace(0.0, 2.0 * math.pi, 1000)

    # Family of 20 delicate phase-shifted harmonic ribbon layers
    n_layers = 20
    for j in range(n_layers):
        u = j / (n_layers - 1)
        dphi = (u - 0.5) * 0.65
        scale = 0.86 + 0.16 * math.sin(u * math.pi)
        xs = np.full_like(ts, cx)
        ys = np.full_like(ts, cy)
        for amp, freq, ph in terms:
            ang = freq * ts + ph + dphi * (1.0 if freq > 0 else -0.6)
            xs += (R_unit * scale * amp) * np.cos(ang)
            ys += (R_unit * scale * amp) * np.sin(ang)
        pts = list(zip(xs.tolist(), ys.tolist()))
        col = _mix(ac2, ac, u)
        is_hero = (j == n_layers // 2)
        base_a = (0.16 + 0.16 * math.sin(u * math.pi)) if light else (0.12 + 0.14 * math.sin(u * math.pi))
        _stroke_glow_path(
            ctx, pts, col,
            2.9 if is_hero else 1.15,
            alpha=0.90 if is_hero else base_a,
            glow=(is_hero and not light), light=light,
        )

    # Architectural epicycle circles & vector arm frozen at golden instant t_star
    t_star = 0.78
    jx, jy = cx, cy
    arm_cols = [fg2, ac2, ac, p["magenta"]]
    for idx, (amp, freq, ph) in enumerate(terms):
        rad = R_unit * 1.02 * amp
        ang = freq * t_star + ph
        nx = jx + rad * math.cos(ang)
        ny = jy + rad * math.sin(ang)

        ctx.set_source_rgba(*arm_cols[idx], (0.32 if light else 0.24) if idx == 0 else (0.42 if light else 0.36))
        ctx.set_line_width(1.3 if idx == 0 else 1.5)
        ctx.arc(jx, jy, rad, 0, 2 * math.pi)
        ctx.stroke()

        ctx.set_source_rgba(*arm_cols[idx], 0.78)
        ctx.set_line_width(2.0 if idx == 0 else 1.7)
        ctx.move_to(jx, jy)
        ctx.line_to(nx, ny)
        ctx.stroke()

        ctx.set_source_rgba(*arm_cols[idx], 0.90)
        ctx.arc(jx, jy, 3.8, 0, 2 * math.pi)
        ctx.fill()

        jx, jy = nx, ny

    # Tracer jewel at epicycle tip
    ctx.set_source_rgba(*ac, 0.24)
    ctx.arc(jx, jy, 16.0, 0, 2 * math.pi); ctx.fill()
    ctx.set_source_rgb(*ac)
    ctx.arc(jx, jy, 5.5, 0, 2 * math.pi); ctx.fill()

    # Right-margin projected harmonic time-series waveform y(t) connected by dashed ray
    wx0, wx1 = W * 0.81, W * 0.92
    ctx.set_source_rgba(*ac, 0.48)
    ctx.set_line_width(1.2)
    ctx.set_dash([5.0, 6.0])
    ctx.move_to(jx, jy)
    ctx.line_to(wx0, jy)
    ctx.stroke()
    ctx.set_dash([])

    ctx.set_source_rgba(*fg3, 0.28 if light else 0.22)
    ctx.set_line_width(1.0)
    ctx.move_to(wx0, H * 0.16); ctx.line_to(wx0, H * 0.80); ctx.stroke()

    wave_pts = []
    for k in range(280):
        frac = k / 279.0
        tk = t_star - frac * 2.0 * math.pi
        val_y = cy + sum(R_unit * 1.02 * amp * math.sin(freq * tk + ph) for amp, freq, ph in terms)
        wave_pts.append((wx0 + frac * (wx1 - wx0), val_y))
    _stroke_glow_path(ctx, wave_pts, ac, 2.2, alpha=0.86, glow=not light, light=light)

    ctx.set_source_rgb(*ac)
    ctx.arc(wx0, jy, 4.5, 0, 2 * math.pi); ctx.fill()

    _editorial_frame(ctx, W, H, p, "07 / HARMONIC ANALYSIS", p.get("name", ""))
    _draw_formula_block(
        ctx, W, H, p,
        "Fourier Synthesis",
        [r"f(t) = \a{\sum_{n=1}^{\infty}} \p{a_n\cos\, n\omega t + b_n\sin\, n\omega t}"],
        pos="bl",
        eq_size=44.0,
    )


# ============================================================================
# 8. KANAGAWA LOTUS (light) — Ukiyo-e Stacked KdV Soliton Wave Ridges
# ============================================================================
@poster("kdv-solitons")
def kdv_solitons(ctx, W, H, p):
    light = p["mode"] == "light"
    # Render backdrop to an offscreen surface so ridge occlusions blend with ZERO box seam
    bg_surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    bg_ctx = cairo.Context(bg_surf)
    _fill_backdrop(bg_ctx, W, H, p, glow_center=(0.56, 0.44), glow_strength=0.09 if light else 0.13)

    ctx.set_source_surface(bg_surf, 0, 0)
    ctx.paint()

    # Dramatic stacked ridge-plot of two colliding Korteweg-de Vries solitons
    x0, x1 = W * 0.12, W * 0.90
    y_top, y_bot = H * 0.22, H * 0.75
    n_rows = 28
    xs = np.linspace(-8.2, 8.2, 480)

    ac, ac2, fg3 = p["accent"], p["accent2"], p["fg3"]

    for row in range(n_rows):
        u = row / (n_rows - 1)
        t_val = -2.35 + 4.70 * u  # tall fast soliton sweeps in, collides at t=0, emerges phase-shifted
        y_line = y_top + u * (y_bot - y_top)

        # Exact Hirota 2-soliton solution (k1=1.50 tall fast, k2=1.02 shorter slow)
        k1, k2 = 1.50, 1.02
        eta1 = k1 * (xs - (k1 ** 2) * t_val)
        eta2 = k2 * (xs - (k2 ** 2) * t_val)
        A12 = ((k1 - k2) / (k1 + k2)) ** 2
        e1 = np.exp(np.clip(-eta1, -30, 30))
        e2 = np.exp(np.clip(-eta2, -30, 30))
        f = 1.0 + e1 + e2 + A12 * e1 * e2
        fx = -k1 * e1 - k2 * e2 - A12 * (k1 + k2) * e1 * e2
        fxx = (k1 ** 2) * e1 + (k2 ** 2) * e2 + A12 * ((k1 + k2) ** 2) * e1 * e2
        wave = 2.0 * (f * fxx - fx * fx) / (f * f)

        amp = 185.0
        pts = [
            (x0 + (xv - xs[0]) / (xs[-1] - xs[0]) * (x1 - x0), y_line - wv * amp)
            for xv, wv in zip(xs, wave)
        ]

        # 1. Pixel-exact seamless occlusion using the pre-rendered backdrop surface
        ctx.new_path()
        ctx.move_to(x0, y_line + 85.0)
        for sx, sy in pts:
            ctx.line_to(sx, sy)
        ctx.line_to(x1, y_line + 85.0)
        ctx.close_path()
        ctx.set_source_surface(bg_surf, 0, 0)
        ctx.fill()

        # Smooth Gaussian accent2 bloom through the nonlinear collision zone
        coll = math.exp(-((t_val / 0.85) ** 2))
        base_col = _mix(fg3, ac, 0.25 + 0.75 * u)
        col = _mix(base_col, ac2, coll * 0.90)

        # 2. Delicate translucent ink/glow wash just beneath each wave crest
        peak_y = min(sy for _, sy in pts)
        if y_line - peak_y > 8.0:
            wash = cairo.LinearGradient(0, peak_y, 0, y_line + 6.0)
            wash.add_color_stop_rgba(0.0, *col, (0.16 + 0.12 * coll) if light else (0.18 + 0.14 * coll))
            wash.add_color_stop_rgba(0.75, *col, 0.03)
            wash.add_color_stop_rgba(1.0, *col, 0.0)
            ctx.new_path()
            ctx.move_to(x0, y_line)
            for sx, sy in pts:
                ctx.line_to(sx, sy)
            ctx.line_to(x1, y_line)
            ctx.close_path()
            ctx.set_source(wash)
            ctx.fill()

        # 3. Crisp wave crest line (with subtle bloom on dark collision crests)
        lw = 1.45 + 1.0 * u + 1.15 * coll
        alpha = min(0.96, 0.42 + 0.44 * u + 0.35 * coll)
        _stroke_glow_path(ctx, pts, col, lw, alpha=alpha, glow=(not light and coll > 0.45), light=light)

    _editorial_frame(ctx, W, H, p, "08 / NONLINEAR WAVES", p.get("name", ""))
    _draw_formula_block(
        ctx, W, H, p,
        "Korteweg–de Vries Soliton",
        [r"\frac{\partial u}{\partial t} + \a{6u\frac{\partial u}{\partial x}} + \frac{\partial^3 u}{\partial x^3} = 0"],
        pos="bl",
        eq_size=46.0,
    )
