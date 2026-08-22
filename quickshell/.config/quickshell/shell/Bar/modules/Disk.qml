import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

StatItem {
    id: root

    icon: Icons.disk
    value: SysStat.diskText
    tint: SysStat.diskCritical ? Theme.error : SysStat.diskWarning ? Theme.warning : Theme.secondaryFixedDim

    Tip {
        item: root
        active: root.hovered
        text: "Root " + SysStat.diskText + " used"
    }
}
