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

    // waybar's "margin-bottom": the gap between the bar and whatever tiles
    // under it. Optional in a profile, so it defaults to 0 rather than to the
    // fallback table.
    readonly property int marginBottom: {
        const v = parseInt(profile.BAR_MARGIN_BOTTOM, 10);
        return isNaN(v) ? 0 : v;
    }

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

    // --- the slab axis -------------------------------------------------------
    //
    // A profile that declares SLABS_* is a different topology, not different
    // numbers: three detached surfaces that grow downward, rather than one strip
    // of pills. Bar.qml branches on `slabbed` and everything below is inert for
    // the three capsule profiles, which keep the properties above untouched.
    //
    // The legacy keys are still read from a slab profile because theme-set
    // validates them and still generates waybar's config from them -- see the
    // note at the bottom of bars/slabs.sh.
    readonly property bool slabbed: profile.SLABS_LEFT !== undefined || profile.SLABS_CENTER !== undefined || profile.SLABS_RIGHT !== undefined

    readonly property var slabsLeft: profile.SLABS_LEFT || []
    readonly property var slabsCenter: profile.SLABS_CENTER || []
    readonly property var slabsRight: profile.SLABS_RIGHT || []

    // The conditional slab. Not part of the left/centre/right triple because it
    // is not always on screen -- SlabBar puts it beside the left slab and Slab
    // hides it whenever nothing inside it has anything to say.
    readonly property var slabsMedia: profile.SLABS_MEDIA || []

    readonly property int edgeMargin: num("EDGE_MARGIN")
    readonly property int slabRadius: num("SLAB_RADIUS")
    readonly property int dividerInset: num("DIVIDER_INSET")
    readonly property int revealMax: num("REVEAL_MAX")

    readonly property int slabPaddingV: pair("SLAB_PADDING", 0)
    readonly property int slabPaddingH: pair("SLAB_PADDING", 1)

    // The bar window is this tall when slabbed. Only `height` is the exclusive
    // zone; the rest is transparent canvas the reveals grow into, masked down to
    // the slabs themselves so it stays click-through.
    readonly property int windowHeight: slabbed ? height + edgeMargin + revealMax : height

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
