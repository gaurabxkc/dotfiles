import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// Above the critical threshold the module stops being a glyph you can ignore:
// it switches to the alarm icon and pins the reading open, which is what
// format-critical did in waybar.
StatItem {
    id: root
    icon: SysStat.temperatureCritical ? Icons.tempCritical : Fmt.ramp(Icons.temp, Math.min(1, SysStat.temperature / 90))
    value: SysStat.temperature + "°C"
    expanded: SysStat.temperatureCritical || alt
    tint: SysStat.temperatureCritical ? Theme.error : Theme.secondaryFixedDim

    property bool alt: false
    onActivated: alt = !alt

    Tip {
        item: root
        active: root.hovered
        text: "Package " + SysStat.temperature + "\u00B0C"
    }
}
