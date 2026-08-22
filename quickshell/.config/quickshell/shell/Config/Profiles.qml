pragma Singleton

import Quickshell

// The non-geometry axes of the theme state.
//
// theme-set still owns these values and still validates them; nothing is
// generated from them any more. The bar profile's geometry lives in Sizing --
// this is the rest: which launcher layout, which panel widget set.
Singleton {
    id: root

    readonly property string bar: Theme.state.BAR || "capsules"
    readonly property string launcher: Theme.state.LAUNCHER || "spotlight"
    readonly property string panel: Theme.state.PANEL || "full"
    readonly property string prompt: Theme.state.PROMPT || "tokyo"
    readonly property string font: Theme.state.FONT || "iosevka"

    // The panel profiles differ only in which widgets they carry.
    readonly property bool panelShowsMedia: panel !== "minimal"
    readonly property bool panelShowsSliders: panel !== "minimal"
    readonly property bool panelShowsToggles: panel === "full"
    readonly property bool panelShowsAppVolume: panel === "full"
    readonly property bool panelShowsUtilities: panel === "full"
}
