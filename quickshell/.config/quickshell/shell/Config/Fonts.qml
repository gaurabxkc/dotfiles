pragma Singleton

import Quickshell
import Quickshell.Io
import "../lib/ShVars.js" as Sh

// The active font profile, read from theme/fonts/<FONT>.sh.
//
// The generated fonts.css declared three tiers because GTK needed an explicit
// fallback chain: Geist for latin text, Symbols Nerd Font for the 86 icon
// glyphs, Iosevka Nerd Font Propo for the equaliser blocks.
//
// None of the three carries over as a list. Qt's QML font value type exposes
// `family`, singular -- there is no `families` to hand a chain to. Glyph
// fallback happens a level down in fontconfig instead, which finds Symbols Nerd
// Font for an icon codepoint the UI face lacks. Where a module is nothing but
// icons, it names `symbols` outright rather than relying on that.
//
// The third tier is gone for good: the equaliser is drawn with Rectangles here,
// not with U+2581..U+2587, so nothing needs the block elements. `mono` stays
// because it is still the right face for anything tabular.
Singleton {
    id: root

    property var profile: fallback

    readonly property var fallback: ({
            UI: "Geist", MONO: "Iosevka Nerd Font", MONO_STYLE: "SemiBold",
            SIZE_BAR: "10", SIZE_TERM: "14"
        })

    readonly property string ui: profile.UI || fallback.UI
    readonly property string mono: profile.MONO || fallback.MONO
    readonly property string symbols: "Symbols Nerd Font"

    // The GTK font (gtk-3.0/settings.ini), which is what swaync drew in; its
    // stylesheet sets sizes only. The control centre and toasts use it.
    property string gtk: "Segoe UI Variable Static Text"

    // Deliberately NOT a fallback chain of [ui, symbols]: the mono face is
    // itself Nerd-patched and would serve the icons at monospace metrics beside
    // proportional text. One face each, and fontconfig covers the gaps.

    // Declared, never inherited. With no size set anywhere the bar silently took
    // the GTK default from gtk-3.0/settings.ini, so changing the desktop font
    // resized the bar.
    readonly property int size: parseInt(profile.SIZE_BAR || fallback.SIZE_BAR, 10)
    readonly property int sizeSmall: size - 1
    readonly property int sizeLarge: size + 1
    readonly property int weight: 500

    FileView {
        path: Quickshell.env("HOME") + "/.config/gtk-3.0/settings.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const m = text().match(/^gtk-font-name=(.*?)(?:,)?\s+\d+(?:\.\d+)?\s*$/m);
            if (m)
                root.gtk = m[1].replace(/,$/, "").trim();
        }
    }

    FileView {
        path: Theme.themeDir + "/fonts/" + (Theme.state.FONT || "iosevka") + ".sh"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: {
            const p = Sh.parse(text());
            if (p.UI)
                root.profile = p;
        }
    }
}
