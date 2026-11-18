import QtQuick
import Quickshell
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// custom/touch-float, custom/touch-close, custom/osk: the touch dock.
//
// Present only while Tablet.active -- the fold switch, or `desk-touch on`.
// The status scripts still supply the tooltip and the OSK's live state, but
// they only look at the fold switch, so the glyph falls back to `glyph` when
// they print nothing under a forced "on". No capsule: these are bare glyphs sized for
// a fingertip (padding 0 12px, 12pt), from the rule at the foot of style.css.
Pill {
    id: root

    property string statusCommand: ""
    property string action: ""
    property bool danger: false
    property string glyph: ""

    shown: Tablet.active
    painted: false
    marginH: 0
    marginV: 0
    padL: 12
    padR: 12

    onClicked: Quickshell.execDetached(["sh", "-c", action])

    Script {
        id: script
        command: ["sh", "-c", root.statusCommand]
        signalNo: 10
    }

    Tip {
        item: root
        active: root.hovered
        x: root.pointerX
        y: root.pointerY
        text: script.tooltip
    }

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        text: script.text || root.glyph
        pt: 12
        color: root.danger && root.hovered ? Theme.error : Theme.secondaryFixedDim
    }
}
