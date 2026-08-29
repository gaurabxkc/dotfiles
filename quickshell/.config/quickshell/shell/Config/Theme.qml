pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/ShVars.js" as Sh

// The live palette.
//
// theme-set stays the source of truth and the only writer; this just reads what
// it already maintains. Two chained FileViews -- ~/.config/theme/state names the
// active palette, palettes/<name>.sh holds it -- and every role below is a
// binding, so a theme switch recolours the shell on the next frame with no
// regeneration and no reload.
//
// That is the whole reason the waybar/rofi/swaync generators can retire: they
// existed because those toolkits could only be themed by writing a file and
// signalling a reload.
Singleton {
    id: root

    readonly property string themeDir: Quickshell.env("HOME") + "/.config/theme"

    // Parsed contents of ~/.config/theme/state (THEME, FONT, BAR, LAUNCHER,
    // PROMPT, PANEL, WALLPAPER).
    property var state: ({})

    // Raw palette variables. Seeded with Nord so every colour binding below is
    // valid on the very first frame -- before the FileViews resolve, and on a
    // machine where the palette file is missing or malformed. Without this the
    // log fills with "Unable to assign [undefined] to QColor" and the bar paints
    // black on black.
    property var palette: fallback

    readonly property var fallback: ({
            NAME: "Nord",
            BG0: "2e3440", BG1: "3b4252", BG2: "434c5e", BG3: "4c566a",
            FG0: "eceff4", FG1: "e5e9f0", FG2: "d8dee9", FG3: "8fbcbb",
            ACCENT: "88c0d0", ACCENT2: "81a1c1",
            RED: "bf616a", ORANGE: "d08770", YELLOW: "ebcb8b", GREEN: "a3be8c",
            CYAN: "8fbcbb", BLUE: "5e81ac", MAGENTA: "b48ead",
            BORDER_ACTIVE: "88c0d0", BORDER_INACTIVE: "4c566a"
        })

    readonly property string name: palette.NAME || "unknown"
    readonly property string wallpaper: state.WALLPAPER || ""

    FileView {
        id: stateFile
        path: root.themeDir + "/state"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: root.state = Sh.parse(text())
    }

    FileView {
        id: paletteFile
        path: root.themeDir + "/palettes/" + (root.state.THEME || "nord") + ".sh"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: {
            const p = Sh.parse(text());
            // A truncated read (mid-write, unreadable file) would blank the
            // shell. Require the one key every palette must have.
            if (p.BG0)
                root.palette = p;
        }
    }

    // theme-set's reload_all() calls this over IPC. It is not redundant with
    // watchChanges: atomic_write() is mktemp + mv, which replaces the inode, and
    // QFileSystemWatcher can silently drop a watch across a rename-replace. The
    // watch is the fast path for hand-edits; this is the guarantee.
    function reload() {
        stateFile.reload();
        paletteFile.reload();
    }

    // ---- Material 3 roles -------------------------------------------------
    //
    // Transcribed from theme-set's gen_waybar (the mapping that fed
    // waybar/tokens/colors.css), rationale included. Names are the matugen role
    // names in camelCase, so the vocabulary survives if the palette is ever
    // swapped for a real matugen run.

    // --- why every "on-" role is bound here instead of above ------------------
    //
    // QML reads `onFoo:` as a signal handler for a property named `foo`. Every
    // role below is `on` + a role that is ALSO declared in this file --
    // onSurface beside surface, onPrimary beside primary -- so the initialiser
    // was parsed as handler code, the binding never attached, and the property
    // kept the default a QColor gets: BLACK.
    //
    // c("FG0") returned the right colour the whole time; the property bound to
    // it did not. It hid for so long because the capsule bar draws all of its
    // text with secondaryFixedDim, and the one place a broken role did show --
    // the active workspace glyph, onPrimary -- was black on a light accent and
    // read as deliberate. On the slabs bar it is onSurface text on a dark slab,
    // which is invisible.
    //
    // Declaring them before their partner does not help, and neither does
    // qualifying the call as root.c(...). Only binding at runtime by name does.
    // A role with no partner (onGadget, in a scratch singleton) binds normally,
    // so the trigger is the name collision rather than the "on" prefix itself.
    //
    // They lose `readonly` as the price of this. Nothing assigns them.
    Binding { target: root; property: "onBackground";            value: root.c("FG0") }
    Binding { target: root; property: "onSurface";               value: root.c("FG0") }
    Binding { target: root; property: "onSurfaceVariant";        value: root.c("FG1") }
    Binding { target: root; property: "onPrimary";               value: root.c("BG0") }
    Binding { target: root; property: "onPrimaryContainer";      value: root.c("FG1") }
    Binding { target: root; property: "onPrimaryFixed";          value: root.c("BG0") }
    Binding { target: root; property: "onPrimaryFixedVariant";   value: root.c("ACCENT") }
    Binding { target: root; property: "onSecondary";             value: root.c("BG0") }
    Binding { target: root; property: "onSecondaryContainer";    value: root.c("FG1") }
    Binding { target: root; property: "onSecondaryFixed";        value: root.c("BG0") }
    Binding { target: root; property: "onSecondaryFixedVariant"; value: root.c("FG2") }
    Binding { target: root; property: "onTertiary";              value: root.c("BG0") }
    Binding { target: root; property: "onTertiaryContainer";     value: root.c("FG1") }
    Binding { target: root; property: "onTertiaryFixed";         value: root.c("BG0") }
    Binding { target: root; property: "onTertiaryFixedVariant";  value: root.c("ACCENT2") }
    Binding { target: root; property: "onError";                 value: root.c("BG0") }
    Binding { target: root; property: "onErrorContainer";        value: root.c("FG0") }

    function c(key) {
        return Sh.hex(palette[key] || fallback[key]);
    }

    readonly property color background: c("BG0")
    property color onBackground
    readonly property color surface: c("BG0")
    readonly property color surfaceDim: c("BG0")
    readonly property color surfaceBright: c("BG3")
    readonly property color surfaceVariant: c("BG3")
    readonly property color surfaceTint: c("ACCENT")
    readonly property color surfaceContainerLowest: c("BG0")
    readonly property color surfaceContainerLow: c("BG0")

    // The module backdrop. The bar window itself is transparent, so this is what
    // all module text sits on. Kept dark (BG1) so text clears WCAG AA on every
    // palette and stays legible over any wallpaper; high/highest step up from it
    // for hover states.
    readonly property color surfaceContainer: c("BG1")
    readonly property color surfaceContainerHigh: c("BG2")
    readonly property color surfaceContainerHighest: c("BG3")

    property color onSurface
    property color onSurfaceVariant
    readonly property color primary: c("ACCENT")
    property color onPrimary
    readonly property color primaryContainer: c("BG2")
    property color onPrimaryContainer
    readonly property color primaryFixed: c("ACCENT")
    readonly property color primaryFixedDim: c("ACCENT")
    property color onPrimaryFixed
    property color onPrimaryFixedVariant
    readonly property color inversePrimary: c("ACCENT")

    readonly property color secondary: c("FG1")
    property color onSecondary
    readonly property color secondaryContainer: c("BG2")
    property color onSecondaryContainer
    readonly property color secondaryFixed: c("FG1")

    // The main body-text colour (clock, battery, widgets), despite the "dim" in
    // the name -- it must be a real foreground.
    readonly property color secondaryFixedDim: c("FG1")
    property color onSecondaryFixed
    property color onSecondaryFixedVariant
    readonly property color tertiary: c("ACCENT2")
    property color onTertiary
    readonly property color tertiaryContainer: c("BG2")
    property color onTertiaryContainer
    readonly property color tertiaryFixed: c("ACCENT2")
    readonly property color tertiaryFixedDim: c("ACCENT2")
    property color onTertiaryFixed
    property color onTertiaryFixedVariant
    readonly property color error: c("RED")
    property color onError
    readonly property color errorContainer: c("RED")
    property color onErrorContainer
    // success/warning complete the state triad alongside error: charging,
    // warning/critical thresholds, notification states. These were hardcoded
    // catppuccin hex once, which made every alert colour wrong on the other
    // seven palettes. Plain GREEN and YELLOW rather than a tinted container --
    // they are foregrounds over surfaceContainer, the role RED plays via error.
    readonly property color success: c("GREEN")
    readonly property color warning: c("YELLOW")

    readonly property color outline: c("FG3")

    // Used BOTH as the empty-workspace text colour and as the slider trough. It
    // was a background shade (BG3), which made empty workspaces effectively
    // invisible (~1.2:1). FG2 keeps them one step below body text but clears 3:1
    // on every palette, and still reads as a trough. (FG3 was tried first but
    // bottomed out at 1.96:1 on nord.)
    readonly property color outlineVariant: c("FG2")

    readonly property color inverseSurface: c("FG1")
    readonly property color inverseOnSurface: c("BG0")
    readonly property color scrim: "#000000"
    readonly property color shadow: "#000000"
    readonly property color sourceColor: c("ACCENT")

    // ---- Raw hues ---------------------------------------------------------
    // Not M3 roles. The bar reaches for these directly where a specific hue is
    // meant rather than a semantic role (workspace accents, per-app tints).
    readonly property color red: c("RED")
    readonly property color orange: c("ORANGE")
    readonly property color yellow: c("YELLOW")
    readonly property color green: c("GREEN")
    readonly property color cyan: c("CYAN")
    readonly property color blue: c("BLUE")
    readonly property color magenta: c("MAGENTA")
}
