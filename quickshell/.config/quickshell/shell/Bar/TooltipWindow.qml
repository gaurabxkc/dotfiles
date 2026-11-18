import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The tooltip, drawn the way GTK drew waybar's.
//
// Measured off the real thing: a square-cornered box in the capsule colour
// with no border, 6px of padding, the bar's own 9pt text, centred on the
// POINTER (not on the module) and starting 20px below it. Calendar text is
// the fontconfig monospace face at 7.5pt, which is what <tt><small> came to.
//
// The window is a click-through sheet over the whole screen rather than a
// strip under the bar, because the tooltip follows the pointer's height and,
// in preview mode, opens upward from a bar on the bottom edge.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:tooltip"
    WlrLayershell.layer: WlrLayer.Overlay

    // A strip along the bar's edge, just tall enough for the tooltip, rather
    // than the whole screen: this window maps on every hover, and a
    // full-screen one costs ~25 MB of buffers each time.
    anchors {
        top: !root.atBottom
        bottom: root.atBottom
        left: true
        right: true
    }
    readonly property bool atBottom: Shell.preview || !Sizing.atTop
    implicitHeight: Sizing.height * Tablet.zoom + 20 + box.height + 16

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: Tooltip.shown

    // Never takes input: a tooltip that swallowed the click meant for the
    // module under it would be worse than no tooltip.
    mask: Region {}

    // Where the pointer is on screen. The bar's own coordinates are measured
    // from its top edge, and the bar may be at the top or, in preview, the
    // bottom of the screen.
    readonly property real barTop: root.atBottom ? height - Sizing.height * Tablet.zoom : 0
    readonly property real pointerY: barTop + (Tooltip.anchorY >= 0 ? Tooltip.anchorY : Sizing.height * Tablet.zoom / 2)
    readonly property bool above: barTop > 0

    // Icon glyphs sit in the private use areas, which the UI face lacks. Left
    // to fontconfig they come from whichever Nerd-patched face it finds first,
    // so they are pinned to the symbol face, as the bar's own icons are.
    function markup(s) {
        const esc = String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        return esc.replace(/[-]|[\uDB80-\uDBFF][\uDC00-\uDFFF]/g, m => "<span style=\"font-family:'" + Fonts.symbols + "'\">" + m + "</span>").replace(/ {2}/g, " &nbsp;").replace(/\n/g, "<br>");
    }

    RectangularShadow {
        anchors.fill: box
        radius: box.radius
        offset.y: 3
        blur: 10
        color: Style.shadow
    }

    Rectangle {
        id: box

        x: Math.round(Math.max(0, Math.min(root.width - width, Tooltip.anchorX - width / 2)))
        y: Math.round(root.above ? root.pointerY - 20 - height : root.pointerY + 20)
        width: label.implicitWidth + 20
        height: label.implicitHeight + 14
        radius: Style.rSmall
        color: Style.s0
        border.width: Style.outlineWidth
        border.color: Style.outline

        Txt {
            id: label

            x: 10
            y: 7
            rich: !Tooltip.mono
            text: Tooltip.mono ? Tooltip.text : root.markup(Tooltip.text)
            family: Tooltip.mono ? Style.mono : Style.font
            weight: Style.regular
            px: Tooltip.mono ? 11 : Style.small
            linePitch: Tooltip.mono ? 15 : 18
        }
    }
}
