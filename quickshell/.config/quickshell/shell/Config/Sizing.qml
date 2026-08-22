pragma Singleton

import Quickshell
import Quickshell.Io
import "../lib/ShVars.js" as Sh

// Bar geometry, read from theme/bars/<BAR>.sh.
//
// The profile files stay exactly as theme-set knows them -- it still validates
// the axis and lists the choices -- but nothing generates config.jsonc or
// shape.css from them any more. These are read directly instead.
Singleton {
    id: root

    property var profile: fallback

    readonly property var fallback: ({
            NAME: "Capsules", POSITION: "top", HEIGHT: "42", SPACING: "6",
            BAR_BACKGROUND: "transparent", CAPSULE_RADIUS: "20",
            CAPSULE_MARGIN: "4px 5px", CAPSULE_PADDING: "6px 6px",
            WS_BUTTON_RADIUS: "16"
        })

    readonly property string name: profile.NAME || fallback.NAME
    readonly property string position: profile.POSITION || fallback.POSITION
    readonly property bool atTop: position !== "bottom"
    readonly property bool transparentBar: (profile.BAR_BACKGROUND || "transparent") === "transparent"

    readonly property int height: num("HEIGHT")
    readonly property int spacing: num("SPACING")
    readonly property int capsuleRadius: num("CAPSULE_RADIUS")
    readonly property int workspaceRadius: num("WS_BUTTON_RADIUS")

    // CSS shorthand, "4px 5px" -- vertical then horizontal.
    readonly property int marginV: pair("CAPSULE_MARGIN", 0)
    readonly property int marginH: pair("CAPSULE_MARGIN", 1)
    readonly property int paddingV: pair("CAPSULE_PADDING", 0)
    readonly property int paddingH: pair("CAPSULE_PADDING", 1)

    // Module arrangement. Kept as plain name lists; BarLayout maps them to
    // components, which is where an unknown name gets noticed rather than
    // silently dropped the way waybar dropped it.
    readonly property var modulesLeft: profile.MODULES_LEFT || []
    readonly property var modulesCenter: profile.MODULES_CENTER || []
    readonly property var modulesRight: profile.MODULES_RIGHT || []

    function num(key) {
        const v = parseInt(profile[key] !== undefined ? profile[key] : fallback[key], 10);
        return isNaN(v) ? 0 : v;
    }

    function pair(key, index) {
        const parts = String(profile[key] || fallback[key]).trim().split(/\s+/);
        const v = parseInt(parts[Math.min(index, parts.length - 1)], 10);
        return isNaN(v) ? 0 : v;
    }

    FileView {
        path: Theme.themeDir + "/bars/" + (Theme.state.BAR || "capsules") + ".sh"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: {
            const p = Sh.parse(text());
            if (p.HEIGHT)
                root.profile = p;
        }
    }
}
