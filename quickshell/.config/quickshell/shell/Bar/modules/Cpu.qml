import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

StatItem {
    id: root

    icon: Icons.cpu
    value: Fmt.percent(SysStat.cpu)
    tint: SysStat.cpuCritical ? Theme.error : SysStat.cpuWarning ? Theme.warning : Theme.secondaryFixedDim

    Tip {
        item: root
        active: root.hovered
        text: "CPU " + Fmt.percent(SysStat.cpu)
    }
}
