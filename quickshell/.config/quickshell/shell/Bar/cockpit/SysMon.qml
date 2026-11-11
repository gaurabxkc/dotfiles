import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G
import "root:/lib/Fmt.js" as Fmt

// group/sysmon: CPU on the face; memory, temperature and disk behind a hover.
//
// Each reading is `padding: 0 8px; margin-right: 2px` inside the one capsule,
// from the #cpu/#memory/#temperature/#disk rule in widget.css.
Pill {
    id: root

    component Stat: Item {
        property alias icon: label.icon
        property alias value: label.value
        property alias tint: label.tint
        property alias iconPt: label.iconPt
        property alias gapPt: label.gapPt

        height: parent.height
        implicitWidth: label.implicitWidth + 18

        IconText {
            id: label
            x: 8
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Reveal {
        open: root.hovered
        duration: 500

        Stat {
            icon: G.memory
            value: SysStat.memoryText
            tint: SysStat.memoryCritical ? Theme.error : SysStat.memoryWarning ? Theme.warning : Theme.secondaryFixedDim
        }

        Stat {
            icon: SysStat.temperatureCritical ? G.tempCritical : Fmt.step(G.temp, SysStat.temperature, 80)
            value: SysStat.temperature + "°C"
            tint: SysStat.temperatureCritical ? Theme.error : Theme.secondaryFixedDim
            // format-critical: the warning glyph and its en space at 11pt.
            iconPt: SysStat.temperatureCritical ? Fonts.size + 2 : Fonts.size
            gapPt: iconPt
        }

        Stat {
            icon: G.disk
            value: SysStat.diskText
            tint: SysStat.diskCritical ? Theme.error : SysStat.diskWarning ? Theme.warning : Theme.secondaryFixedDim
        }

        handle: Stat {
            icon: G.cpu
            value: SysStat.cpuPercent + "%"
            tint: SysStat.cpuCritical ? Theme.error : SysStat.cpuWarning ? Theme.warning : Theme.secondaryFixedDim
        }
    }
}
