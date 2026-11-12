pragma Singleton

import QtQuick
import Quickshell
import "root:/Config"

// The control centre's and toasts' names for Config/Style.qml values.
//
// These names came from swaync's tokens/variables.css when stage 4 copied
// it; they now map onto the shell's one style, so the panel and toasts match
// the bar, menus and launcher. Nesting follows Style: the window is s0, a
// widget on it s1, a tile inside a widget s2, and corners step down a size
// at each level.
Singleton {
    function a(c, alpha) {
        return Style.a(c, alpha);
    }

    readonly property color bgPanel: Style.s0
    readonly property color bgWidget: Style.s1
    readonly property color bgTile: Style.s2
    readonly property color bgTileHover: Style.s3
    readonly property color bgCritical: a(Theme.errorContainer, 0.92)
    readonly property color bgCriticalHover: Theme.errorContainer
    readonly property color borderCritical: a(Theme.error, 0.55)
    readonly property color shadowCritical: a(Theme.error, 0.35)
    readonly property color btnOn: Style.accent
    readonly property color btnOff: Style.inkDim
    readonly property color accent: Style.accent
    readonly property color accentDim: Style.onFill
    readonly property color accentHover: a(Theme.primary, 0.32)
    readonly property color hoverDim: Style.s3
    readonly property color borderSubtle: Style.outline
    readonly property color borderGlass: Style.outline
    readonly property color textPrimary: Style.ink
    readonly property color textSecondary: Style.inkSoft
    readonly property color textDim: Style.inkDim
    readonly property color textOnAccent: Theme.onPrimary

    readonly property real radiusPanel: Style.rLarge
    readonly property real radiusWidget: Style.rMedium
    readonly property real radiusTile: Style.rMedium
    readonly property real radiusBtn: Style.rSmall

    readonly property int fast: Style.fast
    readonly property int mid: Style.mid

    readonly property string font: Style.font
}
