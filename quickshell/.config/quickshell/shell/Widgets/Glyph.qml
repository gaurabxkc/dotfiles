import QtQuick
import "root:/Config"

// One icon, at the bar's own size.
//
// waybar gave icons no size of their own: they were characters in a label and
// took font-size from `*` like everything else, falling through the family
// list to Symbols Nerd Font. Naming that face here is the same result without
// trusting fontconfig to pick it over the Nerd-patched mono face.
Txt {
    family: Fonts.symbols
    weight: 400
}
