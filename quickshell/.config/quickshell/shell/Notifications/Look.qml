pragma Singleton

import QtQuick
import Quickshell
import "root:/Config"

// swaync's stylesheet as values: tokens/variables.css, with its alpha()
// colours computed from the same theme roles the bar uses. Everything in the
// toasts and the control centre takes its colours and radii from here.
Singleton {
    function a(c, alpha) {
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    readonly property color bgPanel: a(Theme.surfaceContainer, 0.92)
    readonly property color bgWidget: a(Theme.surfaceContainerHigh, 0.85)
    readonly property color bgTile: a(Theme.surfaceContainerLow, 0.92)
    readonly property color bgTileHover: a(Theme.surfaceContainerHigh, 0.96)
    readonly property color bgCritical: a(Theme.errorContainer, 0.92)
    readonly property color bgCriticalHover: Theme.errorContainer
    readonly property color borderCritical: a(Theme.error, 0.55)
    readonly property color shadowCritical: a(Theme.error, 0.35)
    readonly property color btnOn: Theme.primary
    readonly property color btnOff: a(Theme.onSurface, 0.35)
    readonly property color accent: Theme.primary
    readonly property color accentDim: a(Theme.primary, 0.18)
    readonly property color accentHover: a(Theme.primary, 0.32)
    readonly property color hoverDim: a(Theme.surfaceBright, 0.55)
    readonly property color borderSubtle: a(Theme.outlineVariant, 0.4)
    readonly property color borderGlass: a(Theme.outline, 0.3)
    readonly property color textPrimary: Theme.onSurface
    readonly property color textSecondary: Theme.onSurfaceVariant
    readonly property color textDim: Theme.outline
    readonly property color textOnAccent: Theme.onPrimary

    readonly property int radiusPanel: 20
    readonly property int radiusWidget: 12
    readonly property int radiusTile: 12
    readonly property int radiusBtn: 10

    readonly property int fast: 150
    readonly property int mid: 220

    readonly property string font: Fonts.gtk
}
