"""carousel -- the coverflow picker shared by theme-pick, wall-pick and bar-pick.

The centre card is the highlighted item, shown large with its name underneath;
Left/Right slide a neighbour into the centre, Enter chooses, Esc cancels.

This module owns the engine only -- geometry, easing, the layer surface, styling
and input. What a card *is* comes from the caller: `make_card(item)` returns any
Gtk widget, so a picker can hand back a Gtk.Picture of a wallpaper or a
Gtk.DrawingArea that draws a mockup. Everything here is widget-agnostic;
Gtk.Fixed.set_child_transform does not care what it is transforming.

The LD_PRELOAD re-exec that gtk4-layer-shell needs canNOT live here -- by the
time Python imports this module it has already imported gi, which is exactly
what the preload has to beat. Each entry point in bin/ carries its own copy at
the top of the file, before any gi import.
"""

import os
import sys

from palette import (  # noqa: F401  -- re-exported: pickers call carousel.read_palette
    PALETTE_DIR,
    PALETTE_KEYS,
    STATE_FILE,
    THEME_DIR,
    read_palette,
    read_profile,
    rgb,
    state_value,
)

LAYER_SHELL_LIB = "/usr/lib/libgtk4-layer-shell.so"

import math  # noqa: E402

import gi  # noqa: E402

gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
gi.require_version("Gsk", "4.0")
gi.require_version("GdkPixbuf", "2.0")
gi.require_version("Graphene", "1.0")
from gi.repository import Gdk, GLib, Graphene, Gsk, Gtk  # noqa: E402

# ------------------------------------------------------------------ geometry --
CARD_W, CARD_H = 340, 191  # 16:9 -- every card is cropped or drawn to this
SPACING = 212  # centre-to-centre; less than CARD_W, so cards overlap
STAGE_W, STAGE_H = 700, 205
MIN_SCALE = 0.55
VISIBLE_SPAN = 1.5  # only the immediate neighbour each side stays on stage
FADE_BAND = 0.5  # distance over which an outgoing card fades out entirely
EASE_TAU = 0.055  # exponential time constant -- settles in ~180ms
THUMB_W = 720


# The loading helpers -- read_profile, read_palette, state_value, rgb -- moved
# to palette.py so wall-gen can use them without importing Gtk. They are
# imported above rather than referenced through the module, so every existing
# `carousel.read_palette(...)` call site is unchanged.


# ------------------------------------------------------------------- the app --
class Carousel:
    """The picker window. `chosen` holds the selected item after the app quits."""

    def __init__(self, app, items, make_card, palette_for, applied=None, namespace="picker"):
        self.app = app
        self.items = items
        self.make_card = make_card
        self.palette_for = palette_for
        self.namespace = namespace
        self.chosen = None
        self._css = None  # last CSS loaded, so an unchanged palette is a no-op

        self.count = len(items)
        self.index = next(
            (i for i, item in enumerate(items) if item.get("slug") == applied), 0
        )
        self.pos = float(self.index)  # animated, unbounded; wraps via modulo
        self.target = float(self.index)
        self.tick_id = None
        self.last_frame = 0

        self.provider = Gtk.CssProvider()
        self.win = self._build()
        self._restyle()
        self._reorder()
        self._layout()

    # -- construction ------------------------------------------------------
    def _build(self):
        win = Gtk.ApplicationWindow(application=self.app)
        win.set_decorated(False)
        win.add_css_class("picker")

        # Above USER priority on purpose: theme-set symlinks the active GTK theme
        # into ~/.config/gtk-4.0/gtk.css, which GTK loads as the user stylesheet
        # (800). At the usual APPLICATION priority (600) that theme's opaque
        # window background would win and tint everything behind the carousel.
        Gtk.StyleContext.add_provider_for_display(
            Gdk.Display.get_default(),
            self.provider,
            Gtk.STYLE_PROVIDER_PRIORITY_USER + 1,
        )

        self.stage = Gtk.Fixed()

        # The spread-out cards make the Fixed measure far larger than the stage
        # we laid out, which inflates the whole panel. Overlay children are
        # excluded from measurement, so a fixed-size spacer underneath pins the
        # stage to exactly STAGE_W x STAGE_H.
        spacer = Gtk.Box()
        spacer.set_size_request(STAGE_W, STAGE_H)
        self.viewport = Gtk.Overlay()
        self.viewport.set_child(spacer)
        self.viewport.add_overlay(self.stage)
        self.viewport.set_measure_overlay(self.stage, False)

        self.cards = []
        for i, item in enumerate(self.items):
            card = self.make_card(item)
            card.set_size_request(CARD_W, CARD_H)
            card.set_overflow(Gtk.Overflow.HIDDEN)
            card.add_css_class("card")

            click = Gtk.GestureClick()
            click.connect("released", self._on_card_clicked, i)
            card.add_controller(click)

            self.stage.put(card, 0, 0)
            self.cards.append(card)

        self.title = Gtk.Label()
        self.title.add_css_class("title")

        panel = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        panel.add_css_class("panel")
        panel.append(self.viewport)
        panel.append(self.title)
        win.set_child(panel)

        keys = Gtk.EventControllerKey()
        keys.connect("key-pressed", self._on_key)
        win.add_controller(keys)

        self._init_layer_shell(win)
        return win

    def _init_layer_shell(self, win):
        """Overlay layer, no anchors -- the compositor centres it for us."""
        try:
            gi.require_version("Gtk4LayerShell", "1.0")
            from gi.repository import Gtk4LayerShell as LayerShell

            LayerShell.init_for_window(win)
            LayerShell.set_layer(win, LayerShell.Layer.OVERLAY)
            LayerShell.set_keyboard_mode(win, LayerShell.KeyboardMode.EXCLUSIVE)
            LayerShell.set_namespace(win, self.namespace)
        except (ImportError, ValueError, AttributeError):
            # No layer shell: still usable as an ordinary centred window.
            win.set_resizable(False)

    # -- carousel geometry -------------------------------------------------
    def _offset(self, i):
        """Signed distance from centre, taking the short way around the ring."""
        n = self.count
        return ((i - self.pos + n / 2.0) % n) - n / 2.0

    def _layout(self):
        cx, cy = STAGE_W / 2.0, STAGE_H / 2.0
        for i, card in enumerate(self.cards):
            d = self._offset(i)
            if abs(d) > VISIBLE_SPAN:
                card.set_child_visible(False)
                continue
            card.set_child_visible(True)

            scale = max(MIN_SCALE, 1.0 - 0.34 * abs(d))
            # Hold full opacity out to the neighbour, then fade to nothing by the
            # cutoff so a card slides off smoothly instead of popping out.
            fade = min(1.0, max(0.0, (VISIBLE_SPAN - abs(d)) / FADE_BAND))
            card.set_opacity(max(0.20, 1.0 - 0.42 * abs(d)) * fade)

            x = cx + d * SPACING - (CARD_W * scale) / 2.0
            y = cy - (CARD_H * scale) / 2.0
            transform = Gsk.Transform()
            transform = transform.translate(Graphene.Point().init(x, y))
            transform = transform.scale(scale, scale)
            self.stage.set_child_transform(card, transform)

    def _reorder(self):
        """Draw far cards first so the centre one ends up on top.

        Keyed off the selected index rather than the animated position, which
        still points at the outgoing card when a move begins -- ordering by that
        would leave the old centre stacked above the new one.
        """
        n = self.count
        order = sorted(
            range(n), key=lambda i: -abs(((i - self.index + n / 2) % n) - n / 2)
        )
        previous = None
        for i in order:
            self.cards[i].insert_after(self.stage, previous)
            previous = self.cards[i]

        for i, card in enumerate(self.cards):
            if i == self.index:
                card.add_css_class("sel")
            else:
                card.remove_css_class("sel")

    # -- animation ---------------------------------------------------------
    def _start_animation(self):
        if self.tick_id is None:
            self.last_frame = 0
            self.tick_id = self.win.add_tick_callback(self._tick)

    def _tick(self, _widget, clock):
        now = clock.get_frame_time()
        dt = (now - self.last_frame) / 1e6 if self.last_frame else 0.0
        self.last_frame = now
        dt = min(dt, 0.05)  # a long stall shouldn't teleport the carousel

        remaining = self.target - self.pos
        if abs(remaining) < 0.001:
            self.pos = self.target
            self._layout()
            self.tick_id = None
            return GLib.SOURCE_REMOVE

        self.pos += remaining * (1.0 - math.exp(-dt / EASE_TAU))
        self._layout()
        return GLib.SOURCE_CONTINUE

    # -- selection ---------------------------------------------------------
    def _go_to(self, index):
        index %= self.count
        if index == self.index:
            return
        # Move by the shortest signed step so wrapping the last card to the
        # first slides one card, not back across the whole ring.
        n = self.count
        step = ((index - self.index + n / 2) % n) - n / 2
        self.index = index
        self.target += step
        self._restyle()
        self._reorder()
        self._start_animation()

    def _move(self, delta):
        self._go_to(self.index + delta)

    def _restyle(self):
        """Retitle, and recolour if this item's palette differs from the last.

        theme-pick hands back a different palette per card, so the picker
        recolours as you browse. wall-pick and bar-pick hand back the same one
        every time; the CSS string then compares equal and the load is skipped.
        """
        item = self.items[self.index]
        palette = self.palette_for(item) or {}
        self.title.set_text(item.get("name") or item.get("slug") or "")

        def color(key, fallback):
            value = palette.get(key)
            return "#" + value if value else fallback

        css = """
        /* The window keeps GTK's .background class, whose theme background the
           `background` shorthand does not reliably clear -- unset both parts
           explicitly or the surface tints everything behind it. */
        window.picker, window.picker > * {{
            background-color: transparent;
            background-image: none;
            box-shadow: none;
        }}
        /* No panel background or border -- the cards float straight over the
           desktop, so the text carries a shadow to stay legible on any
           wallpaper. */
        .panel {{ background-color: transparent; padding: 6px 10px 4px 10px; }}
        .card {{ border-radius: 10px; background-color: {bg1}; }}
        .card.sel {{ box-shadow: 0 0 0 2px {accent}; }}
        .title {{
            color: {fg0};
            font-size: 17px;
            font-weight: 700;
            text-shadow: 0 1px 4px rgba(0, 0, 0, 0.9);
        }}
        """.format(
            bg1=color("BG1", "#2a2a2a"),
            fg0=color("FG0", "#eeeeee"),
            accent=color("ACCENT", "#7aa2f7"),
        )
        if css != self._css:
            self._css = css
            self.provider.load_from_string(css)

    # -- input -------------------------------------------------------------
    def _on_key(self, _controller, keyval, _keycode, _state):
        if keyval in (Gdk.KEY_Left, Gdk.KEY_h):
            self._move(-1)
        elif keyval in (Gdk.KEY_Right, Gdk.KEY_l):
            self._move(1)
        elif keyval == Gdk.KEY_Home:
            self._go_to(0)
        elif keyval == Gdk.KEY_End:
            self._go_to(self.count - 1)
        elif keyval in (Gdk.KEY_Return, Gdk.KEY_KP_Enter, Gdk.KEY_space):
            self.chosen = self.items[self.index]
            self.app.quit()
        elif keyval in (Gdk.KEY_Escape, Gdk.KEY_q):
            self.app.quit()
        else:
            return Gdk.EVENT_PROPAGATE
        return Gdk.EVENT_STOP

    def _on_card_clicked(self, _gesture, _n_press, _x, _y, index):
        if index == self.index:
            self.chosen = self.items[index]
            self.app.quit()
        else:
            self._go_to(index)


def run(items, make_card, palette_for, applied=None, app_id="dev.gaurab.picker", namespace="picker"):
    """Show the carousel and block until it closes. Returns the chosen item or None."""
    app = Gtk.Application(application_id=app_id)
    holder = {}

    def on_activate(application):
        holder["ui"] = Carousel(
            application, items, make_card, palette_for, applied, namespace
        )
        holder["ui"].win.present()

    app.connect("activate", on_activate)
    app.run([])

    ui = holder.get("ui")
    return ui.chosen if ui else None


def exec_setter(command, args, name):
    """Hand off to a setter script, replacing this process.

    exec (not spawn) so the setter's per-step summary lands on the caller's
    terminal, with LD_PRELOAD dropped so the shell script does not inherit our
    layer-shell shim.
    """
    if not os.access(command, os.X_OK):
        print("%s: %s is not executable" % (name, command), file=sys.stderr)
        return 1
    env = dict(os.environ)
    env.pop("LD_PRELOAD", None)
    os.execve(command, [command] + list(args), env)
