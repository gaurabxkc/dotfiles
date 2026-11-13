pragma Singleton

import QtQuick
import Quickshell

// The shell's one design language. Every piece -- bar, tooltips, menus,
// toasts, the control centre, the launcher -- takes its face, sizes, corners,
// surfaces, selection and motion from here, so they read as one thing rather
// than four setups stitched together.
//
// Chosen 2026-11-12 from the kit previews (qs -c kit): direction C ("Soft")
// with B's tighter corners. Colours still come from the theme palette, so
// every theme-set palette applies.
Singleton {
    id: root

    // --- type ------------------------------------------------------------
    // The GTK font, so the shell and GTK apps share one face. Fonts.gtk
    // follows gtk-3.0/settings.ini, which theme-set writes from the font
    // profile.
    readonly property string font: Fonts.gtk
    readonly property string symbols: Fonts.symbols
    readonly property string mono: Fonts.mono

    readonly property real small: 12
    readonly property real body: 13.5
    readonly property real title: 16

    readonly property int regular: 400
    readonly property int strong: 600

    // --- corners: small for rows and buttons, medium for cards and chips,
    // large for windows. A child inside a parent takes the next size down.
    readonly property real rSmall: 6
    readonly property real rMedium: 10
    readonly property real rLarge: 14

    // --- spacing -----------------------------------------------------------
    readonly property real gap: 10
    readonly property real gapTight: 6

    // --- surfaces: one ladder, used everywhere --------------------------------
    function a(c, al) {
        return Qt.rgba(c.r, c.g, c.b, al);
    }
    readonly property real surfaceAlpha: 0.94
    // windows: launcher, panel, toasts, menus, tooltips
    readonly property color s0: a(Theme.surface, surfaceAlpha)
    // chips and cards sitting on the desktop or inside a window
    readonly property color s1: a(Theme.surfaceContainer, surfaceAlpha)
    // raised: hover, buttons inside cards
    readonly property color s2: a(Theme.surfaceContainerHigh, 0.99)
    // the selected row, the active workspace
    readonly property color s3: Theme.surfaceContainerHighest
    readonly property color outline: a(Theme.outline, 0.35)
    readonly property real outlineWidth: 1

    readonly property color ink: Theme.onSurface
    readonly property color inkSoft: Theme.onSurfaceVariant
    readonly property color inkDim: Theme.outlineVariant
    readonly property color accent: Theme.primary
    readonly property color warning: Theme.warning
    readonly property color danger: Theme.error
    readonly property color good: Theme.success

    // --- selection: a raised row with a short accent bar on its left -------------
    readonly property color selectFill: s3
    // Menus, the launcher and the active workspace use a solid accent fill
    // with dark text instead (the user's choice, 2026-11-14).
    readonly property color menuFill: accent
    readonly property color menuInk: Theme.onPrimary
    readonly property color selectBar: accent
    readonly property real selectBarWidth: 3
    // toggles that are on: an accent wash, accent glyph
    readonly property color onFill: a(Theme.primary, 0.22)
    readonly property color onInk: accent

    // --- shadow -----------------------------------------------------------
    readonly property color shadow: Qt.rgba(0, 0, 0, 0.45)
    readonly property real shadowBlur: 0.6
    readonly property real shadowY: 3

    // --- motion -----------------------------------------------------------
    readonly property int fast: 150
    readonly property int mid: 220
}
